class_name PlotField
extends Node3D
## The path-drawing test field (v1.18): draws the lanes, yards and houses that scripts/plots.gd
## works out, and turns mouse clicks and buttons into calls on it. All the rules are in
## plots.gd and data/plots.json; this file only draws and listens.
##
## Mouse: a click (press and release without dragging) adds a point; the camera is turned with
## the middle button or Q/E (v1.21). Double-click, right-click or Enter finishes the path; Backspace takes back the last
## point; Esc gives up the path being drawn.

const KIND_COLOURS := {
	"strip": Color(0.80, 0.68, 0.42),       # along an open lane
	"through": Color(0.36, 0.56, 0.86),     # shallow block: one house right through
	"pair": Color(0.92, 0.55, 0.22),        # medium block: back to back
	"edge": Color(0.40, 0.70, 0.36),        # deep block: round a courtyard
	"cut": Color(0.78, 0.36, 0.40),         # had to be made shallower to fit
	"wedge": Color(0.62, 0.42, 0.80),       # the wedge house in a sharp junction
	"infill": Color(0.25, 0.72, 0.69),      # a new plot in a gap (v1.20)
	"annex": Color(0.85, 0.85, 0.85),       # a piece added to the house beside it (drawn in a paler shade of that house)
}

static var hill := false                   # is there any relief (hillside or valley)? kept while the scene is reloaded
static var land := "flat"                  # flat / hill (the test hillside, v1.22) / valley (the fixed valley, v1.30)
const LANDS := ["flat", "hill", "valley", "island"]
const LAND_NAMES := {"flat": "flat", "hill": "hillside", "valley": "valley by the sea", "island": "island (Capraia)"}
const STEP_GRADE := 0.2                     # a lane steeper than this (metres up per metre along) is built as steps

var plots := Plots.new()
var at_start := {}                          # A3 (v1.342): variable -> what it is in a game just opened (NewGame.FIELD)
var trees: IslandTrees = null               # A3: set by main.gd: the trees, which plant date palms by this town's piazzas
var reload := Callable()                    # supplied by main.gd: rebuild the scene (the ground changes with `hill`)
var after_refresh := Callable()             # supplied by main.gd: called when the town has been worked out again (ground cover)
var palette_changed := Callable()           # supplied by main.gd: the palette was switched (roofs, paving, sea, sky)
var palette_btn: Button
var panel_extra := Callable()               # supplied by main.gd: (box) adds its own buttons to the panel
var lane_ys := []                           # per lane: the height of its surface at each sample (PackedFloat32Array)
var bases_mi := MeshInstance3D.new()
var base_kit := Node3D.new()                # the kit pieces under hillside houses (v1.42)
static var kit_bases := true
var _kit_copies := {}
var step_kit := Node3D.new()                # false = the stone drawn in code (v1.24)
var _dbg := []                              # where cellar doors and steps went (printed with --timing)
var steps_mi := MeshInstance3D.new()          # doorsteps and landings (v1.24)
var yards := []                             # back yards cut into the hill (v1.23): {"poly": [4 Vector2], "y": float}
var cut := PackedByteArray()                # top-down map of ground that is not drawn, CUT_CELL squares over +-CUT_HALF
var dug := PackedByteArray()                # the same map, back yards only
var court := PackedFloat32Array()           # per square of the plots raster: the level of courtyard paving there, or NAN (v1.25)
var court_draw := PackedFloat32Array()      # the same, spread one square under houses and lanes so no gap shows
var courts := 0
static var CUT_HALF := 140.0             # 140 on the test grounds; the island sets its own half-width (main.gd)


## The square of ground the top-down maps (dug-out ground, wear) cover. With several islands in
## the sea (J1) their squares are packed side by side in one map (Island.pack).
static func maps_rect() -> Rect2:
	if land == "island" and Island.isles.size() > 1:
		var pk := Island.pack(0)
		return Rect2(pk.lo, pk.size)
	return Rect2(-CUT_HALF, -CUT_HALF, 2.0 * CUT_HALF, 2.0 * CUT_HALF)


## A spot on the ground -> the same spot in those maps (itself with one island; INF, INF in
## the open sea between islands).
static func map_spot(p: Vector2) -> Vector2:
	if land == "island" and Island.isles.size() > 1:
		return Island.to_map(p, 0)
	return p


## Which island of the sea a spot is on (0 with one island, on the test grounds and at sea).
static func isle_at(p: Vector2) -> int:
	if land == "island" and Island.isles.size() > 1:
		return maxi(Island.which(p.x, p.y), 0)
	return 0


## Is a spot on ground the maps cover?
static func on_maps(p: Vector2) -> bool:
	if land == "island" and Island.isles.size() > 1:
		return not is_inf(Island.to_map(p, 0).x)
	return absf(p.x) < CUT_HALF and absf(p.y) < CUT_HALF


## What the ground shader needs to find its way in the maps (shaders/isles.gdshaderinc).
static func maps_to_shader(m: ShaderMaterial, which_map := 0) -> void:
	if land == "island" and Island.isles.size() > 1:
		var d := Island.shader_isles(which_map)
		m.set_shader_parameter("isle_n", d.n)
		m.set_shader_parameter("isle_home", d.home)
		m.set_shader_parameter("isle_box", d.box)
		m.set_shader_parameter("isle_shift", d.shift)
	else:
		m.set_shader_parameter("isle_n", 0)
const CUT_CELL := 0.25
var mats := {}
var build_house: Callable                   # (spec: Dictionary) -> Node3D, supplied by main.gd
var cam: Camera3D
var tool := "draw"                          # draw / delete
var drawing := []                           # the points clicked so far (Vector2)
var show_houses := true
var house_nodes := {}                       # key -> Node3D
var lanes_mi := MeshInstance3D.new()
var yards_mi := MeshInstance3D.new()
var plots_mi := MeshInstance3D.new()
var preview_mi := MeshInstance3D.new()
var preview_mat := StandardMaterial3D.new()
var ghost_mat: StandardMaterial3D                  # issue 14: the Build tool's ghost, seen through houses and roofs
var flat_mat := StandardMaterial3D.new()
var status: Label
var draw_btn: Button
var delete_btn: Button
var use_btn: Button
var note := ""                               # what the last click with the use tool did
var _click_pos := Vector2.ZERO
var view_btn: Button
var fill_btn: Button
var slope_btn: Button
var rows_btn: Button                          # Part B (v1.347): "Tidier rows"
var uses_btn: Button
var use_counts := {}                        # how many plots have each use (v1.29)
var view := "houses"                        # houses / plots / uses
var dress_mi := MeshInstance3D.new()          # shop awnings and signs (v1.29)
var life_mi := MeshInstance3D.new()           # things in the yards built in code: pots, jars, washing (v1.32)
var life_props := Node3D.new()                # and the ones from the prop kit
var life_count := 0
var _planned := []                           # every plot of the plan, untouched (v1.34)
var _empty := []                             # the planned plots not built yet, while the town grows
var empty_mi := MeshInstance3D.new()          # their outlines on the ground
var grow_btn: Button
var speed_btn: Button
var _grow_t := 0.0
var _replanned := true                       # did the last refresh work the plan out afresh?
var _court_cut := PackedByteArray()          # the ground mask as the courtyards left it, kept between growth steps
var rows_mi := MeshInstance3D.new()           # paving that only changes with the lanes: yard rows and junction wedges
var life_btn: Button
var households := Households.new()           # the household rules (v1.52); they remember each family's level
var services := []                           # buildings that serve needs: {"kind", "at": Vector2, "y"} (placed from G2 on)
var hh := {}                                 # the households in a few numbers (Households.summary), when they are on
var hh_panel: Label
var hh_btn: Button
var services_node := Node3D.new()            # what the services look like (v1.53)
var springs_mi := MeshInstance3D.new()       # the springs: blue rings on the ground
var reach_mi := MeshInstance3D.new()         # the reach view: markers over the houses
var last_fams := []                          # the families as last worked out, for rent and goals (v1.60)
var brush_use := "fishing"                   # what the function brush gives (A4)
var _brush_set := 0                          # houses changed and skipped by the stroke under way
var _brush_skip := {}
var _brush_why := ""
var well_looks := {}                         # the look each town's well is drawn at (W1)
var building_hook: Callable                  # main.gd: (root, name) builds a piazza-scene building there (B1)
var pad_flights := {}                        # V2: well index -> the first flight of steps its levelled piazza has {out, count, y, r, top}
var rebuild_hook: Callable                   # main.gd: rebuild the whole scene (L3: the terraces switch)
var paving_hook: Callable                    # main.gd: called with each new piazza paving material
var place_kind := "fountain"                 # what the place tool puts down
var reach_view := "off"                      # off / all / one need
var reach_note := ""                         # how many families have each need in reach
var place_btn: Button
var reach_btn: Button
var anywhere_btn: Button
static var fountains_anywhere := false       # the framework's setting: wells only on springs unless this is on
static var keep_clear := true                # v1.57: no house is built where a placed service stands (--overlap = as before)
var blocked := 0                             # how many plots are left empty for that reason
var home_short := {}                         # G7: town id -> why the next family cannot be housed (materials)
var upgrade_short := {}                      # G7: town id -> why a family ready to move up is waiting
var _works_done := {}                        # U1: houses whose work finished in this look at the families
var works_node: Node3D = null                # U1: the scaffolding round houses being made bigger
var _works_sig := ""
var works_ms := 0
var level_log: Array = []                    # G8: each town level reached, in words (for the scripted game)
var upgrades_today := {}                     # G7: town id -> families moved up since the last rent day
var approval_by := {}                        # G6: town id -> Approval.score() result
var left_note := ""
var _take_warn := {}                         # F3: the last "that would take approved plots" warning: {"kind", "at"}
var _usable := []                            # the plan without the plots a service stands on
var trade := {}                              # the game (v1.59): what Trades.work made of the town (who is fed, jobs, boats, stalls); F1: every town's day put together
var trade_by := {}                           # F1: town id -> that town's own day (Trades.work is run town by town)
var fams_by := {}                            # F1: town id -> its families, as the household rules last saw them
var town_sum := {}                           # F1: town id -> that town in a few numbers (Households.summary)
var house_town := {}                         # F1: house id -> the town it belongs to
var _own_maps := {}                          # F1: town id -> walking effort from its well to every lane point
var _cam_t := 0.0
var _cam_town := -1                          # F1: the town last found under the camera
var jump_to := Callable()                    # supplied by main.gd: (Vector2) moves the camera there
var fam_by_house := {}                       # house id -> its families, as the household rules last saw them
var _shore := {}                             # house id -> metres to the sea (worked out once per plan)
var trade_props: Node3D                      # log piles and stone stacks by the trades' doors (A1)
var boats_node := Node3D.new()               # the fishing families' boats
var _boats_sig := ""
var dry_boat := Callable()                   # R9: supplied by main.gd: (node, 0..1) how far out of the water a boat on a ramp is
static var ramps_on := true                  # R9 (v1.181): boats use the boat ramps, and a ramp is solid with a landing; off = flag --noramps
var move_boat := Callable()                  # supplied by main.gd: (node, transform) moves a boat that rides the sea (C1)
var sites_node := Node3D.new()               # building sites: new houses going up in stages (C1)
var sites := []                              # {"id", "key", "t", "top", "root", "walls", "poles", "rafters"}
var _built := {}                             # house ids that have been drawn once (they do not go up in stages again)
var _settler_stage := false
var _stage_new := false                      # v1.275: houses drawn for the first time now go up in stages
var _stock_fed := {}                          # town id -> families fed today from the settlers' own food (T2)
var _arrive_refresh := false                 # true while the town is re-planned because a family arrived
var float_boat := Callable()                 # supplied by main.gd: (node) makes a boat ride the sea
var colours_btn: Button
var _arrivals := {}                          # the game (v1.58): families due to arrive at the next refresh, {town id: families}
var brush_add := true                        # the approve brush: approve, or take back
var approve_btn: Button
var brush_btn: Button
var play_btn: Button
var more_btn: Button
var forget_btn: Button
var clear_btn: Button
var head_lbl: Label
var more_box: VBoxContainer                  # the test tools, folded away while the game rules are on
static var saved_services := []              # placed things, kept while the scene is reloaded: {"land", "kind", "at"}
var well_tab := 0                            # issue 17: the town card's open tab (0 town, 1 piazza and perks, 2 market (A1))
var card_tab := 0                            # overnight 9: the house card's open tab (0 needs, 1 families, 2 function)
var _card_for := ""
var picked = null                            # the house whose function is being chosen (v1.57): its front middle, or null
var picker: PanelContainer                   # the function picker
var picker_box: VBoxContainer
var boxes_btn: Button
var game_ui: GameUI                          # the game's screen (U1): top bar, tool bar, goal card
var old_panel: PanelContainer                # the right-hand panel of buttons: the test tools, once the game has its own screen
var popup_at = null                          # where the pop-up's subject stands (Vector3), or null
var popup_half := 4.0                        # and half its width in metres
static var version_text := ""                # supplied by main.gd for the top bar
var _press := Vector2.ZERO
var _press_button := 0
var _double := false
var _hover := Vector2.ZERO
var _hover_ok := false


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
	for mi in [yards_mi, lanes_mi, plots_mi, preview_mi, bases_mi, steps_mi, dress_mi, life_mi, life_props, empty_mi, rows_mi, services_node, springs_mi, reach_mi, boats_node, sites_node]:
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
	add_child(movers)
	live_view = LiveView.new()                                 # L5: live fish loads on the move
	live_view.name = "LiveLoads"
	live_view.field = self
	add_child(live_view)
	track_view = TrackView.new()                               # plan T3
	track_view.name = "Track"
	track_view.field = self
	add_child(track_view)
	Play.ready()
	for s in saved_services:
		if s.land == land:
			var back := {"kind": s.kind, "at": s.at, "y": height(s.at.x, s.at.y) if hill else 0.0, "off": s.get("off", [])}
			for k in s:                                       # v1.141: every saved detail (piazza height and size, footings, outposts...)
				if k != "land":
					back[k] = s[k]
			services.append(back)
	if Play.on:
		Households.on = true
		Uses.auto = false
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
var _owed := false                        # a new plan whose later parts (shores, courtyards) have not been worked out yet
func refresh(replan := true, by_parts := false) -> void:
	_f2_no += 1
	by_parts = by_parts and spread and _frames_up > 5
	var houses_was: Array = plots.houses
	_drop_steps()                                           # (drawing still waiting from the last one is out of date: this one does it)
	var _fz := Time.get_ticks_usec()                        # plan Q1: the freeze log's parts
	sync_pads()
	_route_obs = null
	_dbg = []
	var t0 := Time.get_ticks_msec()
	_replanned = replan or _planned.is_empty()
	var old_at := {}
	FreezeLog.redraw(_replanned)
	if _replanned:
		plots.ground = (func(q: Vector2) -> float: return height(q.x, q.y)) if hill else Callable()
		old_at = _plot_spots(_planned)
		if old_at.is_empty() and not SaveGame.spots.is_empty():  # the first plan after a load: the saved plan's plots
			old_at = SaveGame.spots
			SaveGame.spots = {}
		_set_piazza_fronts()                                   # v1.169: plots round the piazzas, as along lanes
		plots.fixed = _plan_fixed()                            # R1: approved and built plots are stored, never planned again (G1: and hand-made ones, and bare ground)
		_fz = FreezeLog.part("houses", _fz)
		_ask_lines()
		_generate_near()                                       # F4: only the island that was touched, when that is known
		_after_plan()
		_fz = FreezeLog.part("planning plots", _fz)
		_planned = asked_only(plots.houses)
		_plan_key_was = _plan_key()
	if Play.on and _grow_cottages() > 0:                      # v1.217: cottages came up round a cistern: the plan goes round them
		_replanned = true
		plots.fixed = _plan_fixed()
		_ask_lines()
		plots.generate()
		_after_plan()
		_planned = asked_only(plots.houses)
		_plan_key_was = _plan_key()
		_fz = FreezeLog.part("planning plots", _fz)
	if _replanned:
		if Play.on and not old_at.is_empty():                  # issue 12: families, levels and the rest follow plots that moved a little
			var mv := Play.match_ids(old_at, _plot_spots(_planned), maxf(0.01, float(Play.cfg.get("replan_match_m", 3.0))))
			last_moved = Play.match_ids(old_at, _plot_spots(_planned), 3.0).size()   # (for the level test, also with matching off)
			follow_plots(mv)
			if not SaveGame.pending.is_empty():
				SaveGame.moved = mv
	_owed = _owed or _replanned
	_replanned = _owed
	if Play.on:
		Play.fix_plots(_planned, plots.strips)                  # R1: every approved plot is stored from now on (an old save's, after its first plan)
	_empty = []
	var _t4 := Time.get_ticks_usec()
	var usable := _keep_watered(_keep_clear(_planned))        # no house where a placed service stands (v1.57), nor beyond the water line (W1)
	var T4 := {"clear and water line": Time.get_ticks_usec() - _t4}
	_usable = usable
	if Play.on:                                               # the game (v1.58): houses only on approved plots, as families arrive
		var pcap := func(h: Dictionary) -> int: return Households.family_floors(int(hh.get("house_level", {}).get(house_id(h), 1)))
		Play.origins = {}                                       # T2: later towns fill from their own wells; sites take nobody
		for tid in Towns.ids(false):
			if tid != 0 and bool(Towns.book(tid).placed):
				Play.origins[tid] = Towns.book(tid).at
		Play.blocked = _by_site
		var was_arrive := _arrive_refresh
		_move_settlers(usable)
		T4["settlers"] = Time.get_ticks_usec() - _t4
		var settled := Play.settle(usable, plots.paths[0].pts[0] if plots.paths.size() > 0 else Vector2.ZERO, pcap, _arrivals)
		T4["settle"] = Time.get_ticks_usec() - _t4
		_arrivals = {}
		if _arrive_refresh and not was_arrive:                  # settlers' houses: staged, then back to normal after this pass
			_settler_stage = true
		plots.houses = settled.houses
		_stand(plots.houses)
		_empty = settled.empty
		_level_floors()
	elif Growth.on:
		var cap := Callable()
		if Households.on:                                       # family floors follow household level (v1.54)
			cap = func(h: Dictionary) -> int: return Households.family_floors(int(hh.get("house_level", {}).get(house_id(h), 1)))
		var grown := Growth.apply(usable, plots.paths[0].pts[0] if plots.paths.size() > 0 else Vector2.ZERO, cap)
		plots.houses = grown.houses
		_stand(plots.houses)
		_empty = grown.empty
	else:
		plots.houses = usable.duplicate(true)                 # the later steps write on the houses; the plan stays clean
		_stand(plots.houses)
	var t1 := Time.get_ticks_msec()
	T4["houses copied"] = Time.get_ticks_usec() - _t4
	if OS.get_cmdline_user_args().has("--f3time"):
		print("Before the families' turn (ms, running): %s" % str(T4))
	_fz = FreezeLog.part("the families' day", _fz)          # (settling the families on their plots)
	if by_parts:
		var houses_new: Array = plots.houses
		plots.houses = houses_was
		_steps = [
			[_walks_ahead, "the families' day"],
			[func():
				plots.houses = houses_new
				_refresh_rest(t0, t1), "the families' day"],
		]
		return
	_refresh_rest(t0, t1)


## v1.278: the walking distances of the new lanes, before the families' day asks for them (F1: one map, the same for every town).
func _walks_ahead() -> void:
	if not Households.on or households == null:
		return
	walk_map()


## The rest of refresh(): what follows from the plan.
func _refresh_rest(t0: int, t1: int) -> void:
	var _fz := Time.get_ticks_usec()
	_lane_heights()
	_fz = FreezeLog.part("lanes", _fz)
	_floors()
	_fz = FreezeLog.part("houses", _fz)
	if _replanned:
		_shore = {}
	if Play.on:                                               # the game: functions first, the families' day depends on them
		for h in plots.houses:
			if h.kind != "annex":
				h["shore"] = shore_dist(h)
				h["near"] = near_dists(h.m)
		use_counts = Uses.assign(plots.houses, plots.lines)
		_fz = FreezeLog.part("houses", _fz)
		var lv_before := str(households.house_levels) if households != null else ""
		_households_turn()
		if households != null and str(households.house_levels) != lv_before:   # U1: a house moved up in this look
			_level_floors()
			_floors()
	else:
		_households_turn()
		use_counts = Uses.assign(plots.houses, plots.lines)
	_fz = FreezeLog.part("the families' day", _fz)
	_f2_begin()                                              # F2: each drawing step below skips itself when what it is drawn from is the same
	_stage_new = _stage_new or _arrive_refresh               # v1.275: the houses are drawn a moment later: remember that a family came
	if _settler_stage:
		_settler_stage = false
		_arrive_refresh = false
	_steps = [
		[func():
			_replanned = _owed
			if not _f2_skip("uphill", _f2_key_uphill()):
				_uphill()
				_f2_keep_uphill()
			else:
				_f2_restore_uphill()
			_owed = false
			_draw_preview(), "the uphill map"],
		[func(): _draw_empty(), "houses"],
		[func():
			if not _f2_skip("lanes", _f2_key_lanes()):
				_draw_lanes(), "lanes"],
		[func():
			if not _f2_skip("yards", _f2_key_yards()):
				_draw_yards(), "yards"],
		[func():
			_draw_plots()
			_sync_houses()
			_draw_steps()
			_draw_house_feet()
			_draw_dressing(), "houses"],
		[func():
			if not _f2_skip("life", _f2_key_life()):
				_draw_life(), "town life"],
		[func(): _draw_boats(), "buildings"],
		[func(): _draw_works(), "buildings"],                  # U1
		[func():
			if not _f2_skip("buildings", _f2_key_buildings()):
				services_changed()
			else:                                                 # F2: what services_changed also does each time, which follows the day
				kiln_smoke_update()
				_draw_reach()
				_status(), "buildings"],
		[_ground_steps, "town life"],
		[func():
			_f2_check()                                           # F2: --redrawcheck
			_fill_picker()
			_status(), "houses"],
	]
	if movers:
		movers.dirty = true                                   # follow-on D: the day's trips follow the town
	track_tick += 1                                         # plan T3
	if not (spread and _frames_up > 5):
		finish_steps()
	keep_heights = true
	if OS.get_cmdline_user_args().has("--timing"):
		print("Plots: where ", " | ".join(_dbg))
		print("Plots: rules %d ms, the rest %d ms; " % [t1 - t0, Time.get_ticks_msec() - t1], plots.summary(), " yard rows ", plots.yard_rows.size())


## v1.274: the town's rules are worked out at once; what is drawn from them follows over the next frames, one step at a
## time, so the picture keeps moving. A new refresh takes the place of what is still waiting.
static var spread := false                # main.gd turns it on for play; scripted tests draw everything at once
var _steps := []                          # what is waiting: [what to do, the freeze log's name for it]
var _frames_up := 0
func _drop_steps() -> void:
	for st in _steps:
		if after_parts.has(st[0]):                            # the ground half done: not to be taken as done
			_f2_keys.erase("ground")
	_steps.clear()


func finish_steps() -> void:
	while not _steps.is_empty():
		_one_step()


func _one_step() -> void:
	var st: Array = _steps.pop_front()
	var since := Time.get_ticks_usec()
	(st[0] as Callable).call()
	FreezeLog.part(str(st[1]), since)


func _some_steps() -> void:
	_frames_up += 1
	if _steps.is_empty():
		if _marks_late:
			_marks_late = false
			if water_shown():
				_draw_water()
				if game_ui:
					game_ui.strip_hint.text = tool_hint()
		return
	var until := Time.get_ticks_usec() + int(float(Play.cfg.get("spread", {}).get("frame_ms", 12.0)) * 1000.0)
	while not _steps.is_empty():
		_one_step()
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
		_steps.push_front([after_parts[i], "town life"])


var after_parts: Array = []               # after_refresh in pieces, set by main.gd


# ---------------------------------------------------------------- F1: one walking map

## The walking map: every lane with its heights, the ways of ramps and quays, every piazza and quay as open ground round what stands on it, and
## their flights of steps. Whoever asks how far something is on foot, what is in reach, which way a load goes or which town a spot belongs to
## asks this one map: walk_facts() is what it is made of, walk_map() the map itself (on `households`, or on an object of the asker's own).
## _walk_marks() is the one list of what makes it out of date. It is looked at before every answer, so nobody has to say that something changed.
var _walk := {}                             # {"lanes", "piazzas", "services" (as _hh_services gives them), "walk_key"}
var _walk_seen := 0                         # _walk_marks() when it was made
var _standing := []                         # the houses that stand (plots nobody has built on yet are in nobody's way)
var _standing_no := 0                       # goes up whenever they are not the same ones

func _walk_marks() -> int:
	return hash([plots.lines, plots.paths, plots.half_w, services, Levelling.pads, Levelling.on, hill, well_looks, _standing_no, Towns.natural(), Play.on,
		StoneRun.on("walk"), StoneRun.on("stone"), Quay.on(), Households.open_piazzas, Households.many_hooks, Households.cfg.get("effort", {})])


func _stand(list: Array) -> void:
	_standing = list
	_standing_no += 1


func walk_facts() -> Dictionary:
	var marks := _walk_marks()
	if marks != _walk_seen or _walk.is_empty():
		_walk_seen = marks
		_lane_heights()
		var lanes := _hh_lanes()
		var svs := _hh_services()
		var pz := Households.piazzas_of(svs)
		var key := Households.map_key(lanes, pz)
		if _walk.is_empty() or key != int(_walk.walk_key):     # another map: what was worked out on the last one goes
			_own_maps = {}
			_land_ways = {}
			_cart_ways = {}
			_way_cache = {}
		_walk = {"lanes": lanes, "piazzas": pz, "services": svs, "walk_key": key}
	return _walk


func walk_map(on: Households = null) -> Households:
	var W := walk_facts()
	var hh_: Households = on if on != null else households
	hh_.set_lanes(W.lanes, W.piazzas, int(W.walk_key))
	return hh_


## The lanes with their heights, as the household rules want them.
func _hh_lanes() -> Array:
	var lanes := []
	for li in plots.lines.size():
		var ys := []
		if hill and li < lane_ys.size():
			ys = Array(lane_ys[li])
		lanes.append({"pts": Array(plots.lines[li].pts), "ys": ys, "closed": plots.paths[li].closed, "cart": bool(plots.paths[li].get("cart", false))})
	if StoneRun.on("walk"):                                   # W2: a ramp's way to its piazza or lane is walked as a short lane
		var J := ramp_joins()
		for at in J:
			if J[at].is_empty():
				continue
			var pts := Array(J[at].line)
			var ys := Array(J[at].ys)
			var e: Dictionary = J[at].end
			pts.append((e.at as Vector2) + (e["in"] as Vector2) * (1.0 if str(e.kind) == "piazza" else plots.half_w))
			ys.append(float(e.y))
			lanes.append({"pts": pts, "ys": ys, "closed": false, "cart": false})
		if Quay.on():                                         # Q2: where a quay meets lanes, piazzas, piers and ramps
			for q in quays().standing():
				for w in quays().ways(q):
					lanes.append({"pts": w.pts, "ys": w.ys, "closed": false, "cart": false})
		lanes.append_array(breakwalls().lanes())                # G5: the way out along each breakwall
	return lanes


## What opens a lane's edge: the stone ways of ramps and quays, and (G5) the slopes of breakwalls.
func _lanes_open() -> int:
	return hash([ramp_joins(), breakwalls().all().map(func(e): return e[0].get("land", []))])


## W2: do ramps join what is behind them? With the new stonework or open ground walking on.
static func ramp_joins_on() -> bool:
	return StoneRun.on("stone") or StoneRun.on("walk")


## W2: the stone way behind each boat ramp: ramp's spot -> as RampJoin.find gives ({} = it stands on its own). Found again when
## a piazza, lane, house or building changes.
var _joins := {}
var _joins_for := 0
var _joins_quick := 0                       # D3: the same in short, looked at first
var _joins_kept := {}                       # ... and the last few answers: key -> [joins, runs]
var _runs := {}                             # W2: ramp's spot -> its paved run, joined or not (_ramp_run); emptied with _joins
var _lanes_joins := 0                       # W2: the joins the lanes were last drawn with
func ramp_joins() -> Dictionary:
	if not ramp_joins_on() or not hill:
		return {}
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
	sig.append([plots.lines.size(), plots.lane_length(), hash(lane_ys)])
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
				_joins[s.at] = ramp_join_at(s.at, s.dir)
			if str(s.kind) == "quay" and s.has("poly") and Quay.on():   # Q2: and a quay's way to a lane that runs close by
				var qw := quays().lane_way(s)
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


## W2: what a ramp at this spot would join (a quay's own way to a lane: QuayTool.lane_way).
func ramp_join_at(at: Vector2, dir: Vector2) -> Dictionary:
	if not quays().at(at - dir * 0.9, 0.3).is_empty():         # Q1: it starts from a quay: nothing to join
		return {}
	var C := RampJoin.cfg()
	var within := float(C.within)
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
	var stand := ramp_stand(at, within)
	return RampJoin.find(at, dir, float(harbour_cfg().deck_above_water) - 0.05, targets,
		func(p: Vector2) -> float: return height_raw(p.x, p.y),
		func(p: Vector2) -> bool: return stand.any(func(b: Array) -> bool: return Geometry2D.is_point_in_polygon(p, b[2])))


## The houses and buildings a stone way within so many metres of a spot has to keep clear of: [[middle, half its size, outline], ...]
func ramp_stand(at: Vector2, within: float) -> Array:
	var shapes := []
	for h in _standing:
		if (h.poly[0] as Vector2).distance_to(at) < within + 25.0:
			shapes.append(PackedVector2Array(h.poly))
	for s in services:
		if (s.at as Vector2).distance_to(at) < within + 12.0 and (s.at as Vector2).distance_to(at) > 0.6 and not Towns.has_piazza(str(s.kind)) and not (str(s.kind) in ["dock", "pier", "breakwall", "quay"]):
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
		if s.has("site") or (Play.on and not s.has("town")):
			c = s.duplicate()
		if s.has("site"):
			c.kind = "site"
		if Play.on and not s.has("town"):
			c["town"] = 0
		if Towns.has_piazza(str(s.kind)) and not s.has("site"):    # issue 20: the well stands on its levelled piazza, and its edge can be walked to (B1: a piazzetta too)
			c = c.duplicate() if c == s else c
			if s.has("pad_y") and Levelling.on and hill:
				c["y"] = float(s.pad_y)
			c["edge_r"] = Towns.radius_at(s.at)
			var rims := PackedFloat32Array()                       # follow-on B: the edge in 48 directions
			for k in 48:
				rims.append(Towns.rim(s.at, TAU * k / 48.0))
			c["rim"] = rims
			if StoneRun.on("walk"):
				c["blocks"] = ground_blocks(s.at, Towns.radius_at(s.at) + 8.0)
				c["stairs"] = pad_stairs(s)
		if str(s.kind) == "quay" and s.has("poly") and StoneRun.on("walk") and Quay.on():   # Q2: open ground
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
## down, how many steps], ...].
var _stairs_kept := {}
func pad_stairs(s: Dictionary) -> Array:
	if not (s.has("pad_y") and Levelling.on and hill):
		return []
	var key := hash([s.at, s.pad_y, s.get("lane_entries", []), Towns.shape_of(s.at), ramp_joins(), quays().standing().map(func(q): return q.at)])
	if _stairs_kept.has(key):
		return _stairs_kept[key]
	var C: Dictionary = Levelling.cfg
	var at: Vector2 = s.at
	var y := float(s.pad_y)
	var margin := float(C.margin)
	var tops := []
	var edge: PackedVector2Array = pad_of(at, y).get("poly", PackedVector2Array())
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
	if tops.is_empty():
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
	tops = tops.filter(func(t): return not _ramp_takes(at, t[0], t[1]))
	var out := []
	for t in tops:
		var q: Vector2 = t[0]
		var n := 0
		for i in range(1, 80):
			n = i
			q = (t[0] as Vector2) + (t[1] as Vector2) * (i * float(C.step_tread))
			if y + 0.05 - i * float(C.step_rise) <= quays().land_y(q) + 0.02:
				break
		q += (t[1] as Vector2) * 0.4
		out.append([q, quays().land_y(q), t[0], t[1], n])
	if _stairs_kept.size() > 60:
		_stairs_kept.clear()
	_stairs_kept[key] = out
	return out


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
		if s.has("site") or kind in ["dock", "pier", "breakwall", "slipway", "quay"] or (s.at as Vector2).distance_to(at) > far + 4.0:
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
		out.append(service_shape(s))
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
var water_mi: MeshInstance3D = null
var _water_hover := Vector2(INF, INF)
var water_btn: Button
var cistern_btn: Button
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
	if not WaterLine.on() or not Play.on or not Towns.on:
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
	if spread and _frames_up > 5 and not _steps.is_empty():   # v1.278: the town is still being drawn: the marks come last
		_marks_late = true
		return water_marks
	water_marks_for = key
	water_marks = []
	if not WaterLine.on() or not Play.on or not Towns.on:
		return water_marks
	var t0 := Time.get_ticks_msec()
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
				spots.append({"at": at, "y": float(lane_ys[li][i]) if hill and li < lane_ys.size() and i < lane_ys[li].size() else 0.0, "town": town_on_map(at, true), "out": nrm[i] * side})
			if last >= 0:
				segs.append([spots.size() - 4, spots.size() - 2])
				segs.append([spots.size() - 3, spots.size() - 1])
			last = i
	if spots.is_empty():
		return water_marks
	var eff := water_efforts(spots, _water_held(plots.houses), true)
	for sg in segs:
		var a: Dictionary = spots[sg[0]]
		var b: Dictionary = spots[sg[1]]
		if not watered.has(int(a.town)) or not watered.has(int(b.town)):
			continue
		var e := maxf(float(eff[sg[0]]), float(eff[sg[1]]))
		water_marks.append({"a": a.at, "b": b.at, "ya": float(a.y), "yb": float(b.y), "out": a.out, "band": WaterLine.band(e), "effort": e,
			"by": Cisterns.KIND if WaterLine.in_reach(e) and (water_by[sg[0]] == Cisterns.KIND or water_by[sg[1]] == Cisterns.KIND) else "well"})
	water_marks_ms = Time.get_ticks_msec() - t0
	return water_marks


## W2: the ids of the houses that draw from this cistern (as the household rules last found them).
func cistern_houses(s: Dictionary) -> Array:
	return households.cistern_fed.get(str(s.at), [])


## W2: the cistern's card: its homes, by level, and the room left.
func cistern_lines(s: Dictionary) -> String:
	if s.has("site"):
		return "A cistern is being built here."
	var ids := cistern_houses(s)
	var t := Cisterns.card(ids.size())
	if Cottages.on() and Cisterns.on():                       # v1.217
		var cots := cottages_of(s)
		if cots.is_empty() and ids.is_empty():
			t += "\n" + Cottages.say("none", {"m": roundi(float(Cottages.cfg.lane_most))})
		elif not cots.is_empty():
			t += "\n" + Cottages.say("card", {"n": cots.size(), "free": cots.filter(func(h): return int(Play.homes.get(str(h.pid), 0)) <= 0).size()}) + " " + Cottages.say("how")
	if not ids.is_empty() and Cisterns.on():
		var by_level := {}
		for id in ids:
			var lv := households.house_level_of(str(id)) if Households.ladder() else 1
			by_level[lv] = int(by_level.get(lv, 0)) + 1
		var parts := PackedStringArray()
		var lvs := by_level.keys()
		lvs.sort()
		for lv in lvs:
			parts.append("%d at level %d" % [int(by_level[lv]), int(lv)])
		t += "\nIts homes: " + ", ".join(parts) + "."
	return t


## W2: is this house on rainwater alone, and at the level where that holds it?
func house_capped(id: String, level: int) -> bool:
	return Cisterns.capped(str(households.water_from.get(id, {}).get("by", "")), level)


## W2: the words for a house's water when a cistern feeds it ("" = a well does, or nothing).
func cistern_words(h: Dictionary) -> String:
	var w: Dictionary = households.water_from.get(house_id(h), {})
	if str(w.get("by", "")) != Cisterns.KIND or not Cisterns.on():
		return ""
	return Cisterns.say("fed", {"m": roundi((w.at as Vector2).distance_to(h.m))})


## The marking is shown while the Roads or the Approve plots tool is picked.
func water_shown() -> bool:
	return WaterLine.on() and Play.on and (tool == "draw" or tool == "approve")


func _draw_water() -> void:
	if water_mi == null:
		if not is_inside_tree():
			return
		water_mi = MeshInstance3D.new()
		water_mi.name = "WaterLine"
		water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(water_mi)
	var mb := MeshBuilder.new()
	if water_shown():
		var w := float(WaterLine.cfg.ribbon)
		var lift := float(WaterLine.cfg.lift)
		for m in water_marks_now():
			var o: Vector2 = (m.out as Vector2) * w
			var a: Vector2 = m.a
			var b: Vector2 = m.b
			mb.quad("preview", Vector3(a.x, float(m.ya) + lift, a.y), Vector3(a.x + o.x, float(m.ya) + lift, a.y + o.y), Vector3(b.x + o.x, float(m.yb) + lift, b.y + o.y), Vector3(b.x, float(m.yb) + lift, b.y), Vector3.UP, WaterLine.colour(int(m.band)))
	water_mi.mesh = mb.commit({"preview": preview_mat})


## The hover line: what the nearest marked lane stretch says ("" = the mouse is not near a lane).
func water_hint(at: Vector2) -> String:
	if not water_shown():
		return ""
	var best := {}
	var bd := float(WaterLine.cfg.hover_m)
	for m in water_marks_now():
		var d: float = Geometry2D.get_closest_point_to_segment(at, m.a, m.b).distance_to(at)
		if d < bd:
			bd = d
			best = m
	if not best.is_empty() and str(best.get("by", "")) == Cisterns.KIND:   # W2: ground a cistern with room serves
		return Cisterns.say("line_in", {"n": roundi(float(best.effort)), "lim": roundi(Cisterns.reach()), "lv": Cisterns.level_most()})
	return "" if best.is_empty() else WaterLine.say(float(best.effort))


## O1 (v1.215): where a house touches a piazza or piazzetta: {"at": the point of the piazza's edge in front of
## it, "dir": from there into the piazza, "piazza": the piazza's centre}, or {} if it touches none.
func osteria_front(h: Dictionary) -> Dictionary:
	var R: Dictionary = Uses.cfg.get("osteria_house", {})
	var tol := float(R.get("touch_m", 1.5))
	var best := {}
	var bd := INF
	for sv in services:
		if not Towns.has_piazza(str(sv.kind)) or sv.has("site") or sv.has("house"):
			continue
		var c: Vector2 = sv.at
		for v in h.get("poly", []):
			var d := (v as Vector2).distance_to(c) - Towns.rim(c, ((v as Vector2) - c).angle())
			if d <= tol and d < bd:
				bd = d
				var mid: Vector2 = h.get("c", h.m)
				var a := (mid - c).angle()
				var q := c + Vector2.from_angle(a) * (Towns.rim(c, a) - 0.4)
				best = {"at": q, "dir": (c - q).normalized(), "piazza": c, "town": int(sv.get("town", 0))}
	return best


static var _pointed := 0
func _point_uses_here() -> void:
	if _pointed != get_instance_id() or Households.level_at.is_null():   # after a load the old field is gone: point at this one (v1.330: known by its number, as asking a rule whose field is gone is an error itself)
		_pointed = get_instance_id()
		Uses.piazza_touch = _touches_piazza                    # A4: named functions, never "func(...): ..." here: a nameless one that another script keeps can crash the game as it closes (claude/engine-facts.md)
		Households.level_at = stand_y                          # W1: the height somebody at a spot stands at


func _touches_piazza(h: Dictionary) -> bool:
	return not osteria_front(h).is_empty()


## O1: keep one osteria record at the piazza's edge for each osteria house, and none for any other house.
func _sync_osteria_houses() -> void:
	_point_uses_here()
	var want := {}
	for h in plots.houses:
		if h.kind != "annex" and str(h.get("use", "home")) == "osteria_house":
			var f := osteria_front(h)
			if not f.is_empty():
				want[house_id(h)] = f
	var changed := false
	for i in range(services.size() - 1, -1, -1):
		var sv: Dictionary = services[i]
		if sv.has("house") and (not want.has(str(sv.house)) or (want[str(sv.house)].at as Vector2).distance_to(sv.at) > 0.5):
			services.remove_at(i)
			changed = true
	for id in want:
		if not services.any(func(sv): return str(sv.get("house", "")) == str(id)):
			var f: Dictionary = want[id]
			services.append({"kind": "osteria", "at": f.at, "y": height((f.at as Vector2).x, (f.at as Vector2).y), "town": int(f.town), "house": str(id), "dir": f.dir})
			changed = true
	if changed:
		_save_services()
		services_changed.call_deferred()


## S1: small cobbles in the town's own stone, for ramps and landings (the plain "cobble" is grey, and shade turns grey blue).
func town_cobble(s: Dictionary) -> Material:
	return _floor_mat(3, true, "cobbles", false, s) if StoneRun.on("stone") else mats.get("cobble", mats.get("stone", flat_mat))


## Z2/Z3: the boatyard's ramp and two launch rails, laid down the real ground into the water along its +Z.
func _draw_slip(root: Node3D, s: Dictionary, SL: Dictionary) -> void:
	var mb := MeshBuilder.new()
	var timber := Color(0.42, 0.30, 0.19)
	var stone := Color(0.62, 0.58, 0.52)
	var z := float(SL.start)
	var st := float(SL.step)
	while z < float(SL.start) + float(SL.len):
		var wa: Vector3 = root.transform * Vector3(0, 0, z)
		var wb: Vector3 = root.transform * Vector3(0, 0, z + st)
		var ya := maxf(height(wa.x, wa.z), -0.6)
		var yb := maxf(height(wb.x, wb.z), -0.6)
		var ym := (ya + yb) * 0.5
		var tilt := Basis(Vector3.RIGHT, atan2(ya - yb, st))
		mb.box("paved" if StoneRun.on("stone") else "ramp", Vector3(0, ym - 0.1, z + st * 0.5), Vector3(float(SL.ramp_w), 0.22, st + 0.04), tilt, stone if not StoneRun.on("stone") else Color.WHITE)
		for sg in [-1.0, 1.0]:
			mb.box("ramp", Vector3(float(sg) * float(SL.rail_gap) * 0.5, ym + 0.07, z + st * 0.5), Vector3(0.18, 0.14, st + 0.02), tilt, timber)
		mb.box("ramp", Vector3(0, ym + 0.02, z + st * 0.5), Vector3(float(SL.rail_gap) + 0.6, 0.06, 0.16), Basis.IDENTITY, timber.darkened(0.2))
		if yb < -0.5:
			break
		z += st
	var mi := MeshInstance3D.new()
	mi.name = "Slip"
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.95
	m.vertex_color_is_srgb = StoneRun.on("stone")               # S1: the colours were read as light, not as paint: the ramp came out a plain white slab
	mi.mesh = mb.commit({"ramp": m, "paved": town_cobble(s)})
	root.add_child(mi)


## P1: draw a piazza model at its well.
func _draw_piazza_model(root: Node3D, s: Dictionary, lvl: int) -> void:
	var PM := piazza_model(s)
	var sc: Node3D = load(str(PM.file)).instantiate()
	sc.name = "PiazzaModel"
	root.add_child(sc)
	sc.position = Vector3(float(PM.at[0]), float(PM.y), float(PM.at[1])) - root.position
	var ST: Dictionary = PM.stone
	var st := StandardMaterial3D.new()
	st.vertex_color_use_as_albedo = true
	st.vertex_color_is_srgb = false
	st.albedo_texture = load(str(ST.texture))
	st.albedo_color = Color(float(ST.colour[0]), float(ST.colour[1]), float(ST.colour[2]))
	st.normal_enabled = true
	st.normal_texture = load(str(ST.normal))
	st.normal_scale = float(ST.normal_scale)
	st.roughness = float(ST.rough)
	st.uv1_triplanar = true
	st.uv1_scale = Vector3.ONE * float(ST.uv_scale)
	var bk := StandardMaterial3D.new()
	bk.albedo_color = Color(float(PM.back[0]), float(PM.back[1]), float(PM.back[2]))
	bk.cull_mode = BaseMaterial3D.CULL_DISABLED
	for m in sc.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.name.begins_with("Stone"):
			mi.material_override = st
		elif mi.name.begins_with("Back"):
			mi.material_override = bk
		else:
			mi.material_override = _paving_mat(lvl, false)
	var stt := SurfaceTool.new()                               # plan P2: the steps of the stepped entrances, part of the piazza
	stt.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
		var nrm := (b - a).cross(d - a).normalized()
		for tri in [[a, b, c], [a, c, d], [c, b, a], [d, c, a]]:
			for v in tri:
				stt.set_normal(nrm)
				stt.set_color(Color(0.9, 0.88, 0.84))
				stt.add_vertex((v as Vector3) - root.position)
	for E in piazza_entrances(s):
		if bool(E.level) or int(E.steps) <= 0:
			continue
		any = true
		var o: Vector2 = E.out
		var sd := Vector2(-o.y, o.x) * float(E.width) * 0.5
		var y0 := float(PM.y)
		var rise := float(PM.steps.rise)
		var tread := float(PM.steps.tread)
		for i in int(E.steps):
			var f0: Vector2 = (E.at as Vector2) + o * (i * tread)
			var f1: Vector2 = (E.at as Vector2) + o * ((i + 1) * tread)
			var ty := y0 - (i + 1) * rise
			quad.call(_v3(f0 - sd, ty + rise), _v3(f0 + sd, ty + rise), _v3(f0 + sd, ty), _v3(f0 - sd, ty))        # the riser
			quad.call(_v3(f0 - sd, ty), _v3(f0 + sd, ty), _v3(f1 + sd, ty), _v3(f1 - sd, ty))                      # the tread
			var gy := minf(height_raw(f1.x, f1.y), ty) - 0.5
			for k in [-1.0, 1.0]:                                  # cheeks, so the flight is solid from the side
				quad.call(_v3(f0 + sd * k, gy), _v3(f1 + sd * k, gy), _v3(f1 + sd * k, ty), _v3(f0 + sd * k, ty + rise))
	if any:
		var smi := MeshInstance3D.new()
		smi.name = "EntranceSteps"
		smi.mesh = stt.commit()
		smi.material_override = st
		root.add_child(smi)


## RC5: the card of a carrier: who it is, "carrying 1 of 1", from where and to where. It stays beside the carrier as it
## walks, changes when it turns for home, and closes when it is back.
var carrier_open := {}                       # {"tid", "carrier"} while such a card is open
var _carrier_said := ""
func open_carrier(tid: int, who: String) -> void:
	carrier_open = {"tid": tid, "carrier": who}
	_carrier_said = ""
	_carrier_card()


func _carrier_card() -> void:
	if carrier_open.is_empty() or picker == null or live_view == null:
		return
	var c: Dictionary = live_view.carrier_named(int(carrier_open.tid), str(carrier_open.carrier))
	if c.is_empty() or (_carrier_said != "" and not picker.visible):   # it is home, or the player closed the card
		if picker.visible and _carrier_said != "":
			picker.visible = false
			popup_at = null
		carrier_open = {}
		return
	popup_at = (c.at as Vector3) + Vector3(0, 1.0, 0)
	popup_half = 1.0
	var lines := carrier_lines(c)
	var said := "\n".join(lines)
	if said == _carrier_said:
		return
	_carrier_said = said
	picker.add_theme_stylebox_override("panel", GameUI.panel_style(true))
	picker_box.custom_minimum_size.x = 0
	_card_for = ""
	for ch in picker_box.get_children():
		picker_box.remove_child(ch)
		ch.queue_free()
	picker.set_anchors_preset(Control.PRESET_TOP_LEFT)
	picker.grow_horizontal = Control.GROW_DIRECTION_END
	picker.grow_vertical = Control.GROW_DIRECTION_END
	for i in lines.size():
		var lb := GameUI.style_label(Label.new(), "heading" if i == 0 else "text")
		lb.name = "Carrier%d" % i
		lb.text = lines[i]
		picker_box.add_child(lb)
	picker.reset_size()
	picker.visible = true


## The words of a carrier's card.
func carrier_lines(c: Dictionary) -> PackedStringArray:
	var W: Dictionary = RealCarry.cfg.card
	if c.has("run"):                                          # one of the other goods, on the daily sum
		var R: Dictionary = c.run
		return PackedStringArray([str(W.who[{"mule": "town_mule", "cart": "cart"}.get(str(R.kind), "porter")]),
			str(W.holding).replace("{n}", str(int(R.n))).replace("{room}", str(maxi(int(R.room), int(R.n)))).replace("{good}", Records.name_of(str(R.good))),
			str(W.from).replace("{place}", _place_name(R.from)), str(W.to).replace("{place}", _place_name(R.to))])
	var ld: Dictionary = c.ld
	var id := str(c.carrier)
	var who := str(ld.who)
	var key := "porter"
	if who == "shopper":
		key = "shopper"
	elif who == "child":
		key = "child"
	elif who == "cart":
		key = "cart"
	elif who == "mule":
		key = "store_mule" if id.begins_with("mule:") else "boat_mule"
	elif id.begins_with("p1:"):
		key = "fisher"
	var out := PackedStringArray([str(W.who[key])])
	var n := int(ld.get("n", 0))
	var room := LiveFish.load_of("person" if who == "shopper" else who)
	if n > 0:
		var g := LiveFish.food_of(ld.items[0]) if not (ld.get("items", []) as Array).is_empty() else "fish"
		if who == "shopper":
			room = n                                             # a shopper goes for one crate: 1 of 1
		out.append(str(W.holding).replace("{n}", str(n)).replace("{room}", str(room)).replace("{good}", Records.name_of(g)))
	else:
		out.append(str(W.empty_cart if who == "cart" else W.empty))
	if who == "shopper" and n <= 0:
		out.append(str(W.market))
	elif bool(c.back):
		out.append(str(W.back))
	out.append(str(W.from).replace("{place}", _carry_place(str(ld.from), int(c.tid))))
	out.append(str(W.to).replace("{place}", _carry_place(str(ld.to), int(c.tid))))
	return out


func _carry_place(key: String, _tid: int) -> String:
	if key.begins_with("land:"):
		return str(RealCarry.cfg.card.landing)
	if key.begins_with("home:"):
		return str(RealCarry.cfg.card.home)
	var i := int(key.get_slice(":", 1))
	return "the " + str(Households.cfg.services[str(services[i].kind)].name).to_lower() if i >= 0 and i < services.size() else "a building"


## RC4: can a cart go from a to b: a lane all the way with no steps on it?
var _cart_ways := {}
func _cart_way(a: Vector2, b: Vector2) -> bool:
	walk_facts()                                              # (F1: forgets the ways found on another map)
	var k := "%s>%s" % [a.snapped(Vector2.ONE), b.snapped(Vector2.ONE)]
	if not _cart_ways.has(k):
		_cart_ways[k] = Movers.route(walk_map(), a, b, float(Carrying.cfg.get("cart_grade", 0.2))).size() >= 2
	return _cart_ways[k]


## RC4: a fishing house's chosen drop-off ("Deliver to"), as a LiveFish place key ("store:12", "stall:7"), or "" for
## the nearest (as before). Kept in LiveFish.deliver (house id -> the service's spot), saved with live fish.
func deliver_key(hid: String) -> String:
	if not RealCarry.on:
		return ""
	for h in plots.houses:
		if str(h.get("kind", "")) != "annex" and house_id(h) == hid and LiveFish.deliver.has(hid):
			var at: Vector2 = LiveFish.deliver[hid]
			for i in services.size():
				if (services[i].at as Vector2).distance_to(at) < 0.5 and not services[i].has("site"):
					var k := str(services[i].kind)
					if Trades.cfg.get("stores", {}).has(k):
						return "store:%d" % i
					if Towns.is_stall(k):
						return "stall:%d" % i
	return ""


## RC4: the drop-offs a fishing house may choose: its town's store houses and fish stalls, nearest first.
func deliver_options(h: Dictionary) -> Array:
	var out := []
	var tid := int(h.get("town", 0))
	for i in services.size():
		var sv: Dictionary = services[i]
		if int(sv.get("town", 0)) != tid or sv.has("site"):
			continue
		var k := str(sv.kind)
		if Trades.cfg.get("stores", {}).has(k) or k == "fish_stall":
			var way := track_way(h.m, sv.at)                    # in reach along the lanes, as for the trade's own carrying
			var ys := PackedFloat32Array()
			for q in way:
				ys.append(maxf(0.0, height(q.x, q.y)))
			if Track.effort_of(way, ys) > float(Trades.cfg.trades.fishing.get("carry_reach", 220.0)):
				continue
			out.append({"at": sv.at, "name": str(Households.cfg.services.get(k, {}).get("name", k)), "d": (sv.at as Vector2).distance_to(h.m)})
	out.sort_custom(func(a, b): return float(a.d) < float(b.d))
	return out


## RC4: the "Deliver to" row on a fishing house's card: one button that steps through nearest, then each choice.
func deliver_row(box: VBoxContainer, h: Dictionary) -> void:
	var opts := deliver_options(h)
	var now := "the nearest (as the town chooses)"
	var cur := -1
	var hid := house_id(h)
	if LiveFish.deliver.has(hid):
		for i in opts.size():
			if (opts[i].at as Vector2).distance_to(LiveFish.deliver[hid]) < 0.5:
				cur = i
				now = "%s, %d m away" % [str(opts[i].name), int(opts[i].d)]
	var b := GameUI.style_button(_button(box, " Deliver to: %s › " % now, "Where this family takes its catch: a store house or a fish stall of its town. Click for the next one; after the last comes 'the nearest' again.", func():
		var nx := cur + 1
		if nx >= opts.size():
			LiveFish.deliver.erase(hid)
		else:
			LiveFish.deliver[hid] = opts[nx].at
		_live_sig = ""
		_fill_picker()))
	b.name = "DeliverTo"


## OS2: the fronts of every osteria house, chosen by ShopFronts: {house id: front}. Worked out town by town in a fixed
## order, so each avoids what the town's earlier osterias already have.
var osteria_looks := {}
func _osteria_looks() -> Dictionary:
	ShopFronts.ready()
	var out := {}
	if not ShopFronts.on:
		return out
	var by_id := {}
	for h in plots.houses:
		if h.kind != "annex" and str(h.get("use", "home")) == "osteria_house":
			by_id[house_id(h)] = h
	var svs := services.filter(func(sv): return sv.has("house") and by_id.has(str(sv.house)))
	svs.sort_custom(func(x, y): return str(x.house) < str(y.house))
	var used_by_town := {}
	for sv in svs:
		var h: Dictionary = by_id[str(sv.house)]
		var f := shop_front_for(h, sv, used_by_town.get_or_add(int(sv.get("town", 0)), {}))
		if not f.is_empty():
			out[str(sv.house)] = f
	return out


## OS2: the walls of a house that face the paving in front of it, best first, for ShopFronts.pick.
func shop_walls(h: Dictionary, pc: Vector2) -> Array:
	var poly: Array = h.get("poly", [])
	var hc: Vector2 = h.get("c", h.m)
	var fy := float(h.get("floor_y", 0.0)) if hill else 0.0
	var walls := []
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		if a.distance_to(b) < 1.0:
			continue
		var m := (a + b) * 0.5
		var n := (b - a).normalized().orthogonal()
		if n.dot(m - hc) < 0.0:
			n = -n
		var face := n.dot((pc - m).normalized())
		if face < 0.35 or not Towns.on_piazza(pc, m + n * 0.3, float(Uses.cfg.get("osteria_house", {}).get("touch_m", 1.5)) + 0.3):
			continue
		var foot := m + n * 0.6
		walls.append({"a": a, "b": b, "n": n, "rise": fy - height(foot.x, foot.y) if hill else 0.0, "face": face})
	walls.sort_custom(func(x, y): return float(x.face) > float(y.face))
	return walls


## OS2: may a piece of radius r stand at `at` on the paving at `pc`? On the paving, clear of the well, of every building
## and stall, of every house and of the lanes.
func shop_free(at: Vector2, r: float, pc: Vector2, own: Dictionary) -> bool:
	var steps := r < 0.0                                     # the foot of a door's steps: not on the paving necessarily, but clear of buildings
	r = absf(r)
	if not steps and not Towns.on_piazza(pc, at, -r * 0.6):
		return false
	var SF: Dictionary = ShopFronts.cfg
	for sv in services:
		if sv.has("house"):
			continue
		var k := str(sv.kind)
		if Towns.has_piazza(k):
			if Towns.is_well(k) and (sv.at as Vector2).distance_to(at) < float(SF.get("well_clear", 2.8)) + r:
				return false
			continue
		var S: Dictionary = Households.cfg.services.get(k, {})
		var hf: Array = S.get("half", [1.0, 1.0])
		if (sv.at as Vector2).distance_to(at) < maxf(float(hf[0]), float(hf[1])) + r * 0.7:
			return false
	for h in plots.houses:
		if ((h.c if h.has("c") else h.m) as Vector2).distance_to(at) > 25.0:
			continue
		for q in [at, at + Vector2(r * 0.7, 0), at - Vector2(r * 0.7, 0), at + Vector2(0, r * 0.7), at - Vector2(0, r * 0.7)]:
			if Plots._inside(h.poly, q):
				return false
	if not steps and plots.lane_dist(at) < plots.half_w + r * 0.5:
		return false
	return true


## OS2: the front for one osteria house (empty if no wall faces its paving).
func shop_front_for(h: Dictionary, sv: Dictionary, used: Dictionary) -> Dictionary:
	var f := osteria_front(h)
	if f.is_empty():
		return {}
	var pc: Vector2 = f.piazza
	var walls := shop_walls(h, pc)
	var lv := households.house_level_peek(house_id(h)) if Households.ladder() else 1
	var res: Dictionary = ShopFronts.pick("osteria", house_id(h), walls, func(at: Vector2, r: float) -> bool: return shop_free(at, r, pc, h), clampi(lv, 1, 5), used, int(sv.get("look_try", 0)))
	res["walls"] = walls
	res["level"] = lv
	return res


## OS2: draw a chosen shop front. Wall pieces stand on the house's floor (on its wall, facing out); pieces on the paving
## stand on the paving's height; stone steps lead up to a door above the paving.
func _draw_shop_front(root: Node3D, s: Dictionary, f: Dictionary, mb: MeshBuilder) -> void:
	root.basis = Basis.IDENTITY
	var o := root.position
	var h: Dictionary = {}
	for hh in plots.houses:
		if hh.kind != "annex" and house_id(hh) == str(s.house):
			h = hh
			break
	var fy := (float(h.get("floor_y", 0.0)) if hill else 0.0) if not h.is_empty() else o.y
	for P in f.pieces:
		var at: Vector2 = P.at
		var n: Vector2 = P.n
		var yaw := rad_to_deg(atan2(n.x, n.y)) + float(P.get("turn", 0.0))
		var y := 0.0
		if str(P.kind) == "wall":
			var ground := height((at + n * 0.6).x, (at + n * 0.6).y) if hill else 0.0
			y = ground if bool(P.get("foot", false)) else maxf(fy, ground) + float(P.get("up", 0.0))   # v1.308: "up" lifts the signboard clear of the arch; a piece against the wall stands on the paving in front of it
		else:
			y = height(at.x, at.y) if hill else 0.0
		var node := PropKit.add(root, str(P.prop), Vector3(at.x - o.x, y - o.y, at.y - o.z), yaw, str(P.variant), P.colours)
		if node:
			node.set_meta("shop_piece", str(P.prop))
		var nst := int(P.get("steps", 0))
		if nst > 0:                                         # stone steps from the paving up to the door
			var D: Dictionary = ShopFronts.cfg.shops.osteria.door
			var run := float(D.step_run)
			var ground0 := height((at + n * (0.3 + nst * run)).x, (at + n * (0.3 + nst * run)).y)
			var rise := (fy - ground0) / float(nst)
			var bas := Basis(Vector3.UP, atan2(n.x, n.y))
			for k in nst:
				var top := fy - rise * k
				var c2 := at + n * (0.3 + run * (k + 0.5))
				var bot := ground0 - 0.3
				mb.box("stone", Vector3(c2.x, (top + bot) * 0.5, c2.y), Vector3(float(P.get("step_w", 2.0)), top - bot, run + 0.02), bas)


## O1: an osteria house's front on the piazza: an awning over its door, tables and chairs, pot plants.
func _draw_osteria_front(root: Node3D, s: Dictionary) -> void:
	var dir: Vector2 = (s.get("dir", Vector2(0, 1)) as Vector2).normalized()
	var side := Vector2(-dir.y, dir.x)
	var yaw := rad_to_deg(atan2(dir.x, dir.y))
	root.basis = Basis.IDENTITY
	for P in Uses.cfg.osteria_house.front:
		var off: Vector2 = side * float(P.along) + dir * float(P.out)
		PropKit.add(root, str(P.prop), Vector3(off.x, 0.0, off.y), yaw + float(P.yaw), str(P.get("variant", "")))


## The town as the household rules want it (scripts/households.gd): lanes with heights, the
## houses that stand now with how many floors hold families, and the services.
func households_town() -> Dictionary:
	_sync_osteria_houses()
	var W := walk_facts()
	var houses := []
	var _real := []
	for hi in plots.houses.size():
		var h: Dictionary = plots.houses[hi]
		if h.kind == "annex":
			continue
		_real.append(hi)
		# one family per home floor; the ground floor is not a home in a house of two floors or more (as in growth.gd)
		var homes: int = int(h.get("families", maxi(1, int(h.floors) - 1)))
		house_fn[house_id(h)] = str(h.get("use", "home"))         # F3
		houses.append({"id": house_id(h), "at": h.m, "y": float(h.get("floor_y", 0.0)) if hill else 0.0, "home_floors": homes, "function": h.get("use", "home"), "near": _near_with_landing(h), "level": households.house_level_peek(house_id(h)) if Households.ladder() else homes})   # F3: the fishing house's boats follow its level
	house_town = {}
	if Play.on:                                              # F1: every house carries the town it was approved for
		for k in houses.size():
			houses[k]["town"] = int(plots.houses[_real[k]].get("town", 0))
			house_town[houses[k].id] = int(houses[k].town)
	return {"lanes": W.lanes, "piazzas": W.piazzas, "walk_key": W.walk_key, "houses": houses, "services": (W.services as Array).duplicate()}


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


## The shown town's numbers (F1): what the top bar and the hover panels read.
func shown() -> Dictionary:
	if Play.on and Towns.books.size() > 1:
		return town_sum.get(Towns.active, {})
	return hh


## The shown town's families.
func shown_fams() -> Array:
	if Play.on and Towns.books.size() > 1:
		return fams_by.get(Towns.active, [])
	return last_fams


## The shown town's own day (fish, wood, stone).
func shown_trade() -> Dictionary:
	if Play.on and Towns.books.size() > 1:
		return trade_by.get(Towns.active, {})
	return trade


## Make a town the one the top bar shows; `jump` also moves the camera to its well.
func show_town(tid: int, jump := false) -> void:
	if not Towns.books.has(tid):
		return
	Towns.active = tid
	if jump and jump_to.is_valid() and bool(Towns.book(tid).placed):
		jump_to.call(Towns.book(tid).at)
		_cam_town = tid
	if game_ui:
		game_ui.update()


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


## One town's own numbers, for its well's pop-up (T2): families and each need.
func town_lines(tid: int) -> String:
	var b := Towns.book(tid)
	var s: Dictionary = town_sum.get(tid, {})
	var n := int(s.get("families", 0))
	var t := "%s: %d famil%s. Purse %d coin, stone %d." % [str(b.name) if str(b.name) != "" else "This town", n, "y" if n == 1 else "ies", int(b.purse), int(b.stock.get("stone", 0))]
	var on_line := 0                                          # L2: four needs to a line (the list grew with levels 4 and 5)
	for need in s.get("needs", {}):
		t += "%s%s %d of %d." % ["\n" if on_line % 4 == 0 else " ", str(need_words([need])[0]).trim_prefix("a ").trim_prefix("an ").capitalize().replace(" (shellfish Or Salted Fish)", ""), int(s.needs[need][0]), int(s.needs[need][1])]
		on_line += 1
	if int(b.food) > 0:
		t += "\nFood they brought: enough for %d more family-days." % int(b.food)
	if int(b.due) > 0:
		t += "\n%d settler famil%s still to come: approve plots round this well." % [int(b.due), "y" if int(b.due) == 1 else "ies"]
	return t


## Is this site joined by lanes to the well of the town that founds it (T2)? Carriers walk the lanes.
func site_connected(s: Dictionary) -> bool:
	var w := Towns.well_of(int(s.site.get("from", 0)), services)
	if w < 0:
		return false
	walk_map()
	var dist := households.effort_map([str(services[w].kind)], [services[w]])
	return Households.over(dist, households.hooks(s.at, float(s.get("y", 0.0)))) < INF


## The families of a town with no job: plain homes that are not a stall's seller (T2).
## Returns plot ids, the furthest from the town's well first.
## C1: what a town's day needs to know about its carriers: its mules (from mule stables that are
## built) and what waits at its makers' houses. {} while "Carrying free" is on.
func carry_for(tid: int, svs: Array) -> Dictionary:
	if not Carrying.on or not Towns.on:
		return {}
	var mules_n := 0                                         # M1: each stable brings its own number of mules
	var sheds := 0
	for s in svs:
		if Carrying.is_stable(str(s.kind)) and not s.has("site"):
			mules_n += Carrying.stable_mules(str(s.kind))
		if str(s.kind) == "cart_shed" and not s.has("site"):
			sheds += 1
	var keys := {}                                           # mules plan C1: locks hold only for buildings that still stand
	for s in svs:
		if not s.has("site"):
			keys[Carrying.key_service(s.at)] = true
	for h in plots.houses:
		if h.has("pid"):
			keys[Carrying.key_house(house_id(h))] = true
	var going_up := 0                                        # mules plan C2: the work the town's building sites want comes before "everything else"
	var site_ids := []                                       # carts plan D2: which houses are going up (a cart reaches a site only from a store house, by a way with no steps)
	for st in sites:
		if int(house_town.get(st.id, 0)) == tid:
			going_up += 1
			site_ids.append(st.id)
	return {"carry": {"mules": mules_n, "carts": Carrying.carts(sheds), "queue": Towns.book(tid).get("carry_queue", {}),
		"locks": Carrying.locks_live(Towns.book(tid), keys, mules_n), "site_want": float(going_up) * float(Carrying.cfg.site_work), "sites": site_ids}}


## Mules plan C1: how many mules a town has.
func town_mules(tid: int) -> int:
	var n := 0
	for s in services:
		if Carrying.is_stable(str(s.kind)) and not s.has("site") and int(s.get("town", 0)) == tid:
			n += Carrying.stable_mules(str(s.kind))
	return n


## Mules plan C1: can a mule be locked to this placed thing? A store house, a stall of any kind, a dock.
func lockable(kind: String) -> bool:
	Trades.ready()
	return Carrying.on and bool(Carrying.cfg.get("locks", true)) and (Trades.sells(kind) or Trades.cfg.get("stores", {}).has(kind))


## Mules plan C1: the line "Mules locked here: N" with - and +, for a building's card. `key` = the building's
## lock key; `again` redraws the card. Nothing is added when the town has no mules.
func mule_lock_row(parent: Control, tid: int, key: String, again: Callable) -> void:
	var all := town_mules(tid)
	if all <= 0 or not Carrying.on or not bool(Carrying.cfg.get("locks", true)) or not Play.on:
		return
	var b := Towns.book(tid)
	var here := int(b.get("mule_locks", {}).get(key, 0))
	var free := all - Carrying.locked_count(b)
	var row := HBoxContainer.new()
	row.name = "MuleLock"
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	var lb := HouseCard._label(row, "Mules locked here: %d  (%d of %d roam)" % [here, free, all], "text")
	lb.name = "MuleLockText"
	lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var less: Button = GameUI.style_button(_button(row, " - ", "Free one mule: it roams to any job again.", func():
		Carrying.lock(Towns.book(tid), key, -1, town_mules(tid))
		_live_sig = ""                                         # RC4: the live carriers hear of it now, not at the next sunrise
		refresh(false)
		again.call()))
	less.name = "MuleLess"
	less.disabled = here <= 0
	var more: Button = GameUI.style_button(_button(row, " + ", "Lock one mule to this building: it carries only goods going into or out of here, even when it has nothing to do.", func():
		Carrying.lock(Towns.book(tid), key, 1, town_mules(tid))
		_live_sig = ""
		refresh(false)
		again.call()))
	more.name = "MuleMore"
	more.disabled = free <= 0


## Mules plan C1: where a town's mules are locked, in words, for the stable's card.
func mule_lock_lines(tid: int) -> String:
	var b := Towns.book(tid)
	var parts := PackedStringArray()
	for k in b.get("mule_locks", {}):
		var what := "a building"
		for s in services:
			if Carrying.key_service(s.at) == str(k):
				what = "the " + str(Households.cfg.services[s.kind].name)
		for h in plots.houses:
			if h.has("pid") and Carrying.key_house(house_id(h)) == str(k):
				var fn := str(h.get("use", "home"))
				what = "a %s's house" % (str(Trades.cfg.trades[fn].job).to_lower() if Trades.cfg.trades.has(fn) else "family")
		parts.append("%d to %s" % [int(b.mule_locks[k]), what])
	if parts.is_empty():
		return "No mule is locked to a building: all roam. Lock one from the card of a store house, a stall or a maker's house."
	return "Locked: " + ", ".join(parts) + ". The rest roam."


## C1: the carrying tally of a town's latest day ({} = free).
func carry_tally(tid: int) -> Dictionary:
	return (trade_by.get(tid, {}) as Dictionary).get("carry", {})


## C1: how fast this town's houses go up (a share of the plain speed).
func site_carry_speed(tid: int) -> float:
	if Play.home_cost(Play.families(tid) - 1).is_empty():
		return 1.0
	var tally := carry_tally(tid)
	if tally.is_empty():
		return 1.0 if Carrying.on == false else Play.carry_speed(jobless_homes(tid).size())
	var n := 0
	for s in sites:
		n += 1 if int(house_town.get(s.id, 0)) == tid else 0
	return Carrying.site_speed(tally, n, float(Play.cfg.home_cost.no_carrier_speed))


func jobless_homes(tid: int) -> Array:
	var sellers := {}
	for st in trade.get("stalls", []):
		sellers[str(st.seller)] = true
	var out := []
	var well: Vector2 = Towns.book(tid).at
	for h in plots.houses:
		if h.kind == "annex" or str(h.get("use", "")) != "home" or sellers.has(house_id(h)):
			continue
		if int(h.get("town", 0)) != tid or int(Play.homes.get(Play.plot_id(h), 0)) <= 0:
			continue
		for k in int(Play.homes[Play.plot_id(h)]):
			out.append([-(h.m as Vector2).distance_to(well), Play.plot_id(h)])
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out.map(func(e): return e[1])


## ---- S3: boats are built at a boatyard and belong to their town (rules in boatyard.gd) ----
func boat_book(tid: int) -> Dictionary:
	var b := Towns.book(tid)
	var ids := Towns.ids()
	Boatyard.fleet(b, not ids.is_empty() and int(ids[0]) == tid)
	return b


## The town's boats held by its sea routes and outpost camps: {kind: n}. skip = a camp not to count.
func boats_held(tid: int, skip = null) -> Dictionary:
	var used := {}
	for r in Routes.from_town(tid):
		if not Routes.is_land(r):
			used[str(r.boat)] = int(used.get(str(r.boat), 0)) + 1
	for sv in services:
		if sv.has("outpost") and int(sv.outpost.home) == tid and not (skip != null and is_same(sv, skip)):
			used[str(sv.outpost.boat)] = int(used.get(str(sv.outpost.boat), 0)) + 1
	if not boat_load.is_empty() and int(boat_load.from) == tid:
		used[str(boat_load.boat)] = int(used.get(str(boat_load.boat), 0)) + 1
	var away := Chart.boats_away(tid)                          # X3: boats away exploring
	for k in away:
		used[k] = int(used.get(k, 0)) + int(away[k])
	return used


## All the town's boats in use, the fishing families' gozzi too.
func boats_used(tid: int) -> Dictionary:
	var used := boats_held(tid)
	var fishing := int(trade_by.get(tid, {}).get("hulls_used", 0))
	if fishing > 0:
		used["gozzo"] = int(used.get("gozzo", 0)) + fishing
	return used


## What is left for the fishing families: {kind: n}.
func hulls_for_fishing(tid: int) -> Dictionary:
	var b := boat_book(tid)
	var held := boats_held(tid)
	var out := {}
	for k in Boatyard.fleet(b):
		out[k] = maxi(0, int(b.boats[k]) - int(held.get(k, 0)))
	return out


## "" if the town can put one more boat of this kind to work, else why not.
func boat_free_why(tid: int, kind: String) -> String:
	return Boatyard.cannot_take(boat_book(tid), kind, boats_used(tid))


func town_boatyards(tid: int) -> Array:
	return services.filter(func(sv): return str(sv.kind) == "boatyard" and int(sv.get("town", 0)) == tid and not sv.has("site"))


## The plain homes that give the town's boatyards their boatwrights: {plot id: true}; one
## family for each yard, the nearest free one.
func boatwrights(tid: int) -> Dictionary:
	var out := {}
	var free := jobless_homes(tid)
	for y in town_boatyards(tid):
		var best := ""
		var bd := INF
		for h in plots.houses:
			var pid := Play.plot_id(h)
			if h.kind == "annex" or not free.has(pid) or out.has(pid):
				continue
			var d := (h.m as Vector2).distance_to(y.at)
			if d < bd:
				bd = d
				best = pid
		if best != "":
			out[best] = true
	return out


## One rent day at the town's boatyards.
## (v1.279: with Boats free on too: the orders are paid for, so they are built.)
func boatyard_day(tid: int) -> void:
	var b := boat_book(tid)
	var staffed := boatwrights(tid).size()
	b["yards_staffed"] = staffed
	var out := Boatyard.day(b, staffed)
	for k in out:
		note = "%s: a new %s is launched from the boatyard." % [str(b.name), str(Boatyard.cfg.build[k].name)]
		if game_ui:
			game_ui.toast(note)


func order_boat(tid: int, kind: String) -> String:
	var b := boat_book(tid)
	var B: Dictionary = Boatyard.cfg.build.get(kind, {})
	var why := Boatyard.order(b, kind, town_boatyards(tid).size())
	if why == "":
		Records.note(tid, "wood", "boat_built", int(B.wood))
		Records.note(tid, "coin", "boat_built", int(B.coin))
	return why


## ---- J5: outposts (rules in outposts.gd, numbers in data/outposts.json) ----
var _outpost_boats := {}                # the camp's place as text -> the boat's node
var _outpost_ab := {}                   # the camp's place as text -> [dock end, landing]


## The resource a camp at `at` would work: {"kind", "name", "at"} or {} if none is near enough.
func outpost_resource(at: Vector2) -> Dictionary:
	Outposts.ready()
	var best := {}
	for r in Island.resources():
		if Outposts.camp_for(str(r.kind)) == "":
			continue
		var d := at.distance_to(r.at)
		if d <= float(r.get("radius", 0.0)) + float(Outposts.cfg.kinds[r.kind].within) and (best.is_empty() or d < at.distance_to(best.at)):
			best = r
	return best


## The two ends of an outpost's crossing: [the home dock's end, the landing by the camp], or [].
func outpost_ends(s: Dictionary) -> Array:
	var key := str(s.at)
	if _outpost_ab.has(key):
		return _outpost_ab[key]
	var dock = _dock_of(int(s.outpost.home))
	if dock == null:
		return []
	var a: Vector2 = sea_end_of(dock, 6.0)
	Outposts.ready()                                          # (an outpost's boat in a game loaded on opening: the rules not read yet)
	var L: Dictionary = Outposts.cfg.landing
	var dir := (a - (s.at as Vector2)).normalized()
	var b: Vector2 = s.at
	var d := 0.0
	while d < float(L.look):
		var q: Vector2 = (s.at as Vector2) + dir * d
		if height(q.x, q.y) < float(L.sea_below):
			b = q + dir * float(L.off_shore)
			break
		d += float(L.step)
	_outpost_ab[key] = [a, b]
	return _outpost_ab[key]


## K2: how far an outpost's boat sails one way, round the land (-1 if the home town has no dock).
func outpost_metres(s: Dictionary) -> float:
	var ab := outpost_ends(s)
	return -1.0 if ab.is_empty() else SeaLanes.length(sea_path(ab[0], ab[1]))


## The end of a rent day at every outpost: the workers who went and what the boat brought home.
## P1: the end of the day: every town writes down what it made, used and holds, and who stood
## idle and why (Records has the rule; this gathers what the outposts, routes and building say).
func records_day() -> void:
	if not Records.on:
		return
	Records.today += 1
	for tid in Towns.ids():
		var b := Towns.book(tid)
		var idle := []
		for s in services:                                    # outposts that brought nothing home
			if s.has("outpost") and int(s.outpost.home) == tid and str(s.outpost.get("last", {}).get("why", "")) != "":
				var K: Dictionary = Outposts.cfg.kinds[s.outpost.kind]
				var why := str(s.outpost.last.why)
				var reason := "store_full" if why.contains("at its limit") else "no_workers" if why.begins_with("No ") else ("no_coin" if why.contains("cannot pay") else ("no_boat" if why.contains("dock") else "out_of_reach"))
				idle.append({"good": str(K.good), "reason": reason, "soft": reason == "store_full", "n": int(s.outpost.workers), "at": s.at, "id": "outpost", "words": "The %s brought nothing home: %s" % [str(K.name), why]})
		for r in Routes.list:                                  # boats that sailed empty
			if int(r.from) == tid and int(r.get("short", 0)) > 0:    # C3: the carriers could not load or land it all
				var q_at: Vector2 = b.at
				var qd = _dock_of(tid)
				if qd != null:
					q_at = qd.at
				var sg := str(r.good)
				idle.append({"good": sg if Records.is_stored(sg) else Records.day_key(sg), "reason": "no_carrier", "n": int(r.short), "at": q_at, "id": "route %d" % int(r.id),
					"words": ("%d %s for %s stayed behind: waiting for a carrier on the way" if Routes.is_land(r) else "%d %s for %s stayed on the quay: waiting for a carrier to load or land it") % [int(r.short), str(Routes.cfg.goods[r.good].name), str(Towns.book(int(r.to)).name)]})
			if int(r.from) == tid and bool(r.get("no_dock", false)):   # X1: stone or timber with no dock at one end
				var nd_at: Vector2 = b.at
				var nd = _dock_of(tid)
				if nd != null:
					nd_at = nd.at
				idle.append({"good": str(r.good) if Records.is_stored(str(r.good)) or Routes.is_coin(str(r.good)) else Records.day_key(str(r.good)), "reason": "no_boat", "n": 1, "at": nd_at, "id": "route %d" % int(r.id),
					"words": "The %s route to %s has stopped: %s. Build a dock there, or take the route away and set it up with a gozzo" % [str(Routes.cfg.goods[r.good].name), str(Towns.book(int(r.to)).name), Routes.no_dock_words(int(r.get("no_dock_town", r.to)), town_names())]})
			if int(r.from) == tid and (bool(r.get("no_depth", false)) or bool(r.get("no_berth", false))):   # H2
				var bd = _dock_of(tid)
				var bt := int(r.get("berth_town", tid))
				idle.append({"good": str(r.good) if Records.is_stored(str(r.good)) or Routes.is_coin(str(r.good)) else Records.day_key(str(r.good)), "reason": "no_boat", "n": 1, "at": bd.at if bd != null else b.at, "id": "route %d" % int(r.id),
					"words": ("The %s route to %s did not sail: %s" % [str(Routes.cfg.goods[r.good].name), str(Towns.book(int(r.to)).name), Routes.no_depth_words(bt, str(r.boat), town_names()) if bool(r.get("no_depth", false)) else Routes.no_berth_words(bt, town_names())])})
			if int(r.from) == tid and bool(r.get("empty", false)) and int(r.get("short", 0)) == 0 and not bool(r.get("no_dock", false)):
				var dock_at: Vector2 = b.at
				if _dock_of(tid) != null:
					dock_at = _dock_of(tid).at
				var rg := str(r.good)
				idle.append({"good": rg if Records.is_stored(rg) else Records.day_key(rg), "reason": "nothing_to_sell", "n": 1, "at": dock_at, "id": "route %d" % int(r.id),
					"words": "The boat to %s sailed empty: no spare %s to carry" % [str(Towns.book(int(r.to)).name), str(Routes.cfg.goods[r.good].name)]})
		if home_short.has(tid):                                # homes waiting for materials
			idle.append({"good": "wood" if str(home_short[tid]).contains("wood") else "stone", "reason": "no_input", "n": 1, "at": b.at, "id": "homes", "words": "No new homes: %s" % str(home_short[tid])})
		var waiting := 0
		for s in sites:
			waiting += 1 if int(house_town.get(s.id, 0)) == tid else 0
		if waiting > 0 and not Play.home_cost(Play.families(tid) - 1).is_empty():
			var hands := jobless_homes(tid).size()
			if not carry_tally(tid).is_empty():                 # C1: from what the day's carrying left over
				if site_carry_speed(tid) < 1.0:
					idle.append({"good": "stone", "reason": "no_carrier", "n": waiting, "at": b.at, "id": "sites",
						"words": "%d home%s going up at %d%% speed: waiting for a carrier (porters and mules have %d work left, the sites want %d)" % [waiting, "" if waiting == 1 else "s", roundi(site_carry_speed(tid) * 100.0), roundi(Carrying.left_for_sites(carry_tally(tid))), waiting * int(Carrying.cfg.site_work)]})
			elif Carrying.on and Play.carry_speed(hands) < 1.0:
				idle.append({"good": "stone", "reason": "no_carrier", "n": waiting, "at": b.at, "id": "sites",
					"words": "%d home%s going up slowly: %d famil%s free to carry, %d wanted" % [waiting, "" if waiting == 1 else "s", hands, "y" if hands == 1 else "ies", int(Play.cfg.home_cost.carriers_wanted)]})
		var shipped := shipped_today(tid)
		var work: Dictionary = (trade_by.get(tid, {}) as Dictionary).duplicate()
		work["kept"] = b.get("carry_note", {})                 # issue 19
		var makers: Array = (work.get("makers", []) as Array).duplicate()
		for s in services:                                    # P3: the outposts that brought something home are makers too
			if s.has("outpost") and int(s.outpost.home) == tid and int(s.outpost.get("last", {}).get("made", 0)) > 0:
				makers.append({"good": str(s.outpost.last.good), "stored": true, "job": "The %s" % str(Outposts.cfg.kinds[s.outpost.kind].name), "id": "outpost", "at": s.at, "n": 0, "made": int(s.outpost.last.made)})
		work["makers"] = makers
		var entry := Records.close(tid, Records.today, b.stock, int(b.purse), work, idle, shipped)
		for key in entry.get("goods", {}):                    # v1.170: how many families wanted what this good gives, and how many got it
			var nt := need_tally([tid], str(key))
			if not nt.is_empty():
				entry.goods[key]["wanted"] = int(nt.wanted)
				entry.goods[key]["got"] = int(nt.got)
		if not entry.is_empty():                               # v1.172: the day's store houses and carrying, so the chain screen can look back
			entry["stores"] = Chain.stores_today(self, tid)
			entry["carry"] = Chain.carry_today(self, tid)


## What the boats and the trade post took today of a town's unsold day goods: {good: units}.
func shipped_today(tid: int) -> Dictionary:
	var b := Towns.book(tid)
	var shipped := {}
	for g in Routes.took.get(tid, {}):
		shipped[g] = int(shipped.get(g, 0)) + int(Routes.took[tid][g])
	for g in (b.get("post", {}) as Dictionary).get("took", {}):
		shipped[g] = int(shipped.get(g, 0)) + int(b.post.took[g])
	return shipped


func outposts_day() -> String:
	Outposts.ready()
	if not bool(Outposts.cfg.on):
		return ""
	var said := PackedStringArray()
	var used := {}                                            # home town -> families already out at another camp
	var camp_boats := {}
	for s in services:
		if not s.has("outpost"):
			continue
		var o: Dictionary = s.outpost
		var home := int(o.home)
		var free := maxi(0, jobless_homes(home).size() - int(used.get(home, 0)))
		if not o.has("island"):                                # M1: where its stone is from
			o["island"] = isle_name(s.at)
			o["origin"] = stone_spot_origin(s.at)
		var bk := "%d/%s" % [home, str(o.boat)]                  # S3: the camp needs a boat of its home town's
		camp_boats[bk] = int(camp_boats.get(bk, 0)) + 1
		if Boatyard.on:
			var route_boats := 0
			for rt in Routes.from_town(home):
				if not Routes.is_land(rt) and str(rt.boat) == str(o.boat):
					route_boats += 1
			if Boatyard.owned(boat_book(home), str(o.boat)) - route_boats < int(camp_boats[bk]):
				var nwhy := "no boat: %s has no free %s (order one at a boatyard)" % [str(Towns.book(home).name), str(Outposts.cfg.boats[o.boat].name)]
				o["last"] = {"made": 0, "workers": 0, "why": nwhy, "good": str(Outposts.cfg.kinds[o.kind].good)}
				said.append("nothing from the %s (%s)" % [str(Outposts.cfg.kinds[o.kind].name), nwhy])
				continue
		var r := Outposts.day(o, Towns.book(home), outpost_metres(s), free)
		used[home] = int(used.get(home, 0)) + int(r.workers)
		if int(r.made) > 0:
			said.append("%d %s from the %s" % [int(r.made), str(r.good), str(Outposts.cfg.kinds[o.kind].name)])
		elif str(r.why) != "":
			said.append("nothing from the %s (%s)" % [str(Outposts.cfg.kinds[o.kind].name), str(r.why)])
	return "" if said.is_empty() else "The outposts' boats came home: %s." % ", ".join(said)


## Move every outpost's boat to where it is at this time of day (Outposts.at has the rule).
func _sail_outposts() -> void:
	var live := {}
	var phase := day_phase()
	for s in services:
		if not s.has("outpost"):
			continue
		var ab := outpost_ends(s)
		if ab.is_empty() or int(s.outpost.workers) <= 0:
			continue
		var key := str(s.at)
		var pa := moorings().spot("outpost:" + str(s.at)) if HarbourMaster.on() and land == "island" else {}   # M1: its berth at home
		var course := sea_path(ab[0], ab[1]) if pa.is_empty() else moorings().course_to("outpost:" + str(s.at), pa, ab[1])
		course = boat_ways().way("outpost:" + key, "out" if phase < 0.5 else "back", course)   # E3
		var w := Outposts.at(course[0], ab[1], phase, course)
		var at: Vector2 = w.at
		var head: Vector2 = w.heading
		if not pa.is_empty():
			head = moorings().heading(course, at, head, "moored" if str(w.state) == "home" else ("back" if str(w.state) == "back" else "out"), pa, {})
		var model := str(Outposts.cfg.boats[s.outpost.boat].model)
		live[key] = true
		if _outpost_boats.has(key) and is_instance_valid(_outpost_boats[key]) and str(_outpost_boats[key].get_meta("model", "")) != model:
			_outpost_boats[key].queue_free()
			_outpost_boats.erase(key)
		if not _outpost_boats.has(key) or not is_instance_valid(_outpost_boats[key]):
			var boat := PropKit.add(self, model, Vector3(at.x, 0.0, at.y), 0.0, "Sailing")
			if boat == null:
				continue
			boat.name = "OutpostBoat_%d" % _outpost_boats.size()
			boat.set_meta("model", model)
			_outpost_boats[key] = boat
			if float_boat.is_valid():
				float_boat.call(boat)
		var node: Node3D = _outpost_boats[key]
		var oload := {}                                          # K4: loaded on the way home and at the dock in the evening
		if str(w.state) == "back" or (str(w.state) == "home" and phase > 0.5):
			oload[str(Outposts.cfg.kinds[s.outpost.kind].good)] = int(s.outpost.get("last", {}).get("made", int(s.outpost.workers) * int(Outposts.cfg.kinds[s.outpost.kind].per_worker)))
		_show_cargo(node, model, oload)
		var t := Transform3D(Basis(Vector3.UP, atan2(head.x, head.y)), Vector3(at.x, 0.0, at.y))
		if move_boat.is_valid():
			move_boat.call(node, t)
		else:
			node.transform = t
	for key in _outpost_boats.keys():
		if not live.has(key):
			if is_instance_valid(_outpost_boats[key]):
				_outpost_boats[key].queue_free()
			_outpost_boats.erase(key)


## K2: the course a boat sails from a to b, round the land (sea_lanes.gd). The sea is set up
## the first time a course is asked for: every island's square plus a margin.
func sea_path(a: Vector2, b: Vector2) -> PackedVector2Array:
	SeaLanes.ready()
	if not bool(SeaLanes.cfg.on) or land != "island" or flag("--nosealanes"):
		return PackedVector2Array([a, b])
	if not SeaLanes._h.is_valid():
		var r := Rect2()
		for i in Island.isles.size():
			var s: Dictionary = Island.isles[i]
			var sq := Rect2((s.at as Vector2) - Vector2.ONE * float(s.half), Vector2.ONE * float(s.half) * 2.0)
			r = sq if i == 0 else r.merge(sq)
		SeaLanes.setup(PlotField.height, r)                    # (A4: kept until the game closes, so by its name)
	_sync_pier_blocks()
	return SeaLanes.path(a, b)


## K2: every course a boat is sailing or will sail today: [[a, ..., b], ...] (routes, founding
## boats at sea, outposts). For the "Show boat courses" switch and for the scripted games.
func boat_courses() -> Array:
	var out := []
	for v in Voyages.list:
		out.append(v.get("path", PackedVector2Array([v.a, v.b])))
	for r in Routes.list:
		var da = _dock_of(int(r.from))
		var db = _dock_of(int(r.to))
		if da != null and db != null and not Routes.is_land(r):
			var off := 5.0 + 3.0 * (int(r.id) % 3)
			out.append(sea_path(sea_end_of(da, off), sea_end_of(db, off)))
	for s in services:
		if s.has("outpost"):
			var ab := outpost_ends(s)
			if not ab.is_empty():
				out.append(sea_path(ab[0], ab[1]))
	return out


var show_courses := false
var courses_mi: MeshInstance3D = null
var _courses_sig := ""


## Test tools, "Show boat courses" (or --showlanes): a pale line on the water along each course.
func _draw_courses() -> void:
	var list := boat_courses() if show_courses else []
	var sig := str(list.size()) + str(list.hash())
	if sig == _courses_sig:
		return
	_courses_sig = sig
	if courses_mi == null:
		courses_mi = MeshInstance3D.new()
		courses_mi.name = "BoatCourses"
		courses_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(courses_mi)
	var mb := MeshBuilder.new()
	for c in list:
		for i in (c as PackedVector2Array).size() - 1:
			var p: Vector2 = c[i]
			var q: Vector2 = c[i + 1]
			var n := (q - p).normalized().orthogonal() * 0.7
			mb.quad("preview", Vector3(p.x - n.x, 0.45, p.y - n.y), Vector3(p.x + n.x, 0.45, p.y + n.y), Vector3(q.x + n.x, 0.45, q.y + n.y), Vector3(q.x - n.x, 0.45, q.y - n.y), Vector3.UP, Color(1.0, 0.95, 0.6, 0.85))
	courses_mi.mesh = mb.commit({"preview": preview_mat})


## ---- J3: founding by boat (rules in voyages.gd, numbers in data/boats.json) ----
var boat_plan := {}                     # what the dock's panel is set to: {"boat", "cargo", "settlers"}
var boat_load := {}                     # a boat loaded and waiting at a dock: {"from", "dock", "boat", "cargo", "settlers"}
var _voyage_boats := {}                 # voyage id -> the boat's node


func boat_plan_now() -> Dictionary:
	Voyages.ready()
	if boat_plan.is_empty():
		boat_plan = (Voyages.cfg.default as Dictionary).duplicate(true)
	return boat_plan


## Load the boat set in the panel at this dock. Nothing is taken from the town until it sails.
## Returns "" or why not.
func load_boat(dock: Dictionary) -> String:
	var tid := int(dock.get("town", 0))
	var p := boat_plan_now()
	var why := Voyages.cannot(str(p.boat), p.cargo, int(p.settlers), Towns.book(tid), jobless_homes(tid).size())
	if why == "":
		boat_load = {}
		why = boat_free_why(tid, str(p.boat))                   # S3: the boat must be one of the town's
	if why != "":
		return why
	boat_load = {"from": tid, "dock": sea_end_of(dock, 0.0),
		"boat": str(p.boat), "cargo": (p.cargo as Dictionary).duplicate(), "settlers": int(p.settlers)}
	return ""


## Where a boat for the site at `site` lands, coming from `from`: the first water on the way.
func landing_for(site: Vector2, from: Vector2) -> Vector2:
	Voyages.ready()
	var L: Dictionary = Voyages.cfg.landing
	var dir := (from - site).normalized()
	var d := 0.0
	while d < minf(float(L.look), site.distance_to(from)):
		var q := site + dir * d
		if height(q.x, q.y) < float(L.sea_below):
			return q + dir * float(L.off_shore)
		d += float(L.step)
	return site


## The loaded boat sails for the site at `site_at`. Returns "" or why not.
func send_boat(site_at: Vector2) -> String:
	if boat_load.is_empty():
		return "No boat is loaded. Click a dock and load one."
	var tid := int(boat_load.from)
	var fb := Towns.book(tid)
	var course := sea_path(boat_load.dock, landing_for(site_at, boat_load.dock))   # K2: round the land, and the days follow the real distance
	var r := Voyages.sail(tid, fb, str(boat_load.boat), boat_load.cargo, int(boat_load.settlers), jobless_homes(tid).size(), boat_load.dock, landing_for(site_at, boat_load.dock), site_at, course)
	if str(r.why) != "":
		return str(r.why)
	var v: Dictionary = r.voyage
	Boatyard.sail_away(boat_book(tid), str(boat_load.boat))    # S3: the boat leaves for good
	boat_load = {}
	note = "%s has sailed from %s. It lands in %d day%s." % [Voyages.words(str(v.boat), v.cargo, int(v.settlers)), str(fb.name), int(v.total), "" if int(v.total) == 1 else "s"]
	if game_ui:
		game_ui.toast(note)
	return ""


## X5: gather the depth run's switches at the end of the Test tools, in groups under headings
## (data/ui.json test_groups). Only the order changes; every button keeps what it does.
func _group_test_switches() -> void:
	var G: Dictionary = GameUI.cfg.get("test_groups", {})
	if G.is_empty():
		G = JSON.parse_string(FileAccess.get_file_as_string("res://data/ui.json")).get("test_groups", {})
	var moved := 0
	var wanted := 0
	for grp in G.get("groups", []):
		var head := Label.new()
		head.text = str(grp.heading)
		head.name = "TestGroup_" + str(grp.heading).get_slice(" ", 0) + str(grp.heading).get_slice(" ", 1)
		GameUI.style_label(head, "heading")
		head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		head.custom_minimum_size.x = 200.0
		more_box.add_child(head)
		for st in grp.starts:
			for c in more_box.get_children():
				if c is Button and (c as Button).text.strip_edges().begins_with(str(st)) and c.get_index() < head.get_index():
					more_box.move_child(c, more_box.get_child_count() - 1)
					moved += 1
					break
			wanted += 1
	print("Test tools: %d of %d depth-run switches grouped" % [moved, wanted])


## X3: the island a spot is on, by name ("" = open sea or not the island map).
func isle_name_at(at: Vector2) -> String:
	if land != "island":
		return ""
	var i := Island.which_at(at)
	return str(Island.isles[i].name) if i >= 0 else ""


## X3: is the island under this spot charted (always true off the island map or with the chart off)?
func charted_at(at: Vector2) -> bool:
	var nm := isle_name_at(at)
	return nm == "" or Chart.known(nm)


## X3: the islands not yet charted, by name, in the order of the sea's file.
func uncharted() -> Array:
	var out := []
	if land != "island" or not Chart.on:
		return out
	for S in Island.isles:
		if not Chart.known(str(S.name)):
			out.append(str(S.name))
	return out


var explore_metres := 0.0                                    # X3: the last exploring boat's course, for the scripted game's report

## X3: send one of the town's boats to chart an island. "" or why not.
func explore(tid: int, isle: String, boat: String) -> String:
	var d = _dock_of(tid)
	var has := -1 if not Boatyard.on else int(boat_book(tid).get("boats", {}).get(boat, 0))
	var why := Chart.cannot(isle, boat, has, int(Towns.book(tid).purse), d != null)
	if why != "":
		return why
	var i := Island.index_of(isle)
	var S: Dictionary = Island.isles[i]
	var a: Vector2 = sea_end_of(d, 6.0)
	var mid: Vector2 = S.at
	var b: Vector2 = mid + (a - mid).normalized() * float(S.half)   # off the island's near side: the first open water from its middle
	var dd := 0.0
	while dd < float(S.half):
		var q: Vector2 = mid + (a - mid).normalized() * dd
		if height(q.x, q.y) < -1.0:
			b = q + (a - mid).normalized() * 8.0
			break
		dd += 4.0
	var course := sea_path(a, b)
	var days := Voyages.days_for(boat, SeaLanes.length(course) if course.size() >= 2 else a.distance_to(b))
	var bk := Towns.book(tid)
	bk.purse = int(bk.purse) - int(Chart.cfg.provisions)
	Records.note(tid, "coin", "building", int(Chart.cfg.provisions))
	Chart.send(tid, isle, boat, days, a, b, course)
	explore_metres = SeaLanes.length(course) if course.size() >= 2 else a.distance_to(b)
	note = "A %s sails from %s to chart %s: %d day%s out, as many back." % [boat, str(bk.name), str(S.cfg.get("name", isle)), days, "" if days == 1 else "s"]
	if game_ui:
		game_ui.toast(note)
	return ""


## X3: the end of a rent day for the exploring boats; every island with a town or an outpost
## on it counts as reached. Returns what happened ("" = nothing).
func charts_day() -> String:
	if land != "island":
		return ""
	var res := Chart.day()
	for tid in Towns.ids():
		var tn := isle_name_at(Towns.book(tid).at as Vector2)
		if tn != "":
			Chart.see(tn)
	for sv in services:
		if sv.has("outpost"):
			var on_ := isle_name_at(sv.at as Vector2)
			if on_ != "":
				Chart.see(on_)
	var said := ""
	if not res.charted.is_empty():
		services_changed()                                     # its springs get their rings
	for nm in res.charted:
		var S2: Dictionary = Island.isles[Island.index_of(str(nm))]
		said = "%s is charted: its springs, quarries and fishing grounds are marked now." % str(S2.cfg.get("name", nm))
	return said


## The end of a rent day for the boats at sea: those that arrive land their load. Stone and
## coin count toward the site; a site with everything becomes a town, and the settlers the
## boats brought move there from the founding town. Returns what happened ("" = nothing).
func voyages_day() -> String:
	var said := ""
	for v in Voyages.day():
		var s = null
		for o in services:
			if Towns.is_well(str(o.kind)) and (o.at as Vector2).distance_to(v.site) < 0.5:
				s = o
		var fb := Towns.book(int(v.from))
		if s == null:                                            # the site was taken away meanwhile: the boat brings its load home
			for g in ["stone", "wood"]:
				fb.stock[g] = int(fb.stock.get(g, 0)) + int(v.cargo.get(g, 0))
				Records.note(int(fb.id), g, "back", int(v.cargo.get(g, 0)))
			fb.purse = int(fb.purse) + int(v.cargo.get("coin", 0))
			Records.note(int(fb.id), "coin", "back", int(v.cargo.get("coin", 0)))
			said = "The boat found no site to land at and brought its load home to %s." % str(fb.name)
			if Boatyard.on:
				Boatyard.add(boat_book(int(v.from)), str(v.boat))
			continue
		var nb := Towns.book(int(s.town))
		if Boatyard.on:                                          # S3: the boat stays with the town it landed at
			Boatyard.add(boat_book(int(s.town)), str(v.boat))
		var free := jobless_homes(int(v.from)).size()
		if s.has("site"):
			var got := Voyages.unload(v, s.site, Founding.wants(s.site), nb)
			if Founding.done(s.site):
				s.erase("site")
				Founding.found(nb, free)
				Boatyard.found(boat_book(int(s.town)), "")
				nb.due = mini(int(nb.get("boat_settlers", 0)), free)
				nb.food = int(nb.get("boat_food", 0))
				said = "%s is founded by boat! %d settler famil%s from %s will move there: approve plots round its well." % [str(nb.name) if str(nb.name) != "" else "A new town", int(nb.due), "y" if int(nb.due) == 1 else "ies", str(fb.name)]
				_save_services()
				services_changed()
				refresh(false)
			else:
				var w := Founding.wants(s.site)
				said = "The boat landed %d stone and %d coin at the new town's site; it still wants %d stone and %d coin. Load another boat." % [int(got.stone), int(got.coin), int(w.stone), int(w.coin)]
		else:                                                    # a later boat to a town already founded
			Voyages.unload(v, {}, {}, nb)
			var more := mini(int(v.settlers), free)
			nb.due = int(nb.due) + more
			nb.food = int(nb.get("food", 0)) + int(v.cargo.get("food", 0))
			said = "A boat from %s landed at %s: %s." % [str(fb.name), str(nb.name), Voyages.words(str(v.boat), v.cargo, more)]
	return said


## Move every boat on a founding voyage to where it is now (Voyages.at has the rule).
func _sail_voyages() -> void:
	if Voyages.list.is_empty() and _voyage_boats.is_empty():
		return
	Voyages.ready()
	var phase := day_phase()
	var live := {}
	for v in Voyages.list:
		var id := int(v.id)
		var w := Voyages.at(v, phase, boat_ways().way("voyage:%d" % id, "out", v.path) if v.has("path") else PackedVector2Array())   # E3
		var at: Vector2 = w.at
		var head: Vector2 = w.heading
		live[id] = true
		if not _voyage_boats.has(id) or not is_instance_valid(_voyage_boats[id]):
			var boat := PropKit.add(self, str(Voyages.cfg.boats[v.boat].get("model", v.boat)), Vector3(at.x, 0.0, at.y), 0.0, "Sailing")
			if boat == null:
				continue
			boat.name = "Voyage_%d" % id
			_voyage_boats[id] = boat
			if float_boat.is_valid():
				float_boat.call(boat)
		var node: Node3D = _voyage_boats[id]
		_show_cargo(node, str(Voyages.cfg.boats[v.boat].get("model", v.boat)), v.cargo)   # K4
		var t := Transform3D(Basis(Vector3.UP, atan2(head.x, head.y)), Vector3(at.x, 0.0, at.y))
		if move_boat.is_valid():
			move_boat.call(node, t)
		else:
			node.transform = t
	for id in _voyage_boats.keys():
		if not live.has(id):
			if is_instance_valid(_voyage_boats[id]):
				_voyage_boats[id].queue_free()
			_voyage_boats.erase(id)


## K4: put a boat's load on its deck (crates, stone, barrels; Cargo works out which and where).
## Rebuilt only when what is shown changes. An empty `cargo` clears the deck.
func _show_cargo(boat: Node3D, model: String, cargo: Dictionary) -> void:
	var sig := Cargo.signature(model, cargo)
	if str(boat.get_meta("cargo_sig", "")) == sig:
		return
	boat.set_meta("cargo_sig", sig)
	var old := boat.get_node_or_null("Cargo")
	if old:
		boat.remove_child(old)
		old.queue_free()
	var ps := Cargo.pieces(model, cargo)
	if ps.is_empty():
		return
	var hold := Node3D.new()
	hold.name = "Cargo"
	boat.add_child(hold)
	for p in ps:
		var cols := {}
		for slot in p.get("colours", {}):
			cols[slot] = Color(float(p.colours[slot][0]), float(p.colours[slot][1]), float(p.colours[slot][2]))
		PropKit.add(hold, str(p.prop), p.at, float(p.yaw), str(p.variant), cols, float(p.scale))


## The dock's panel for founding a town by boat: the boat, its cargo, the settlers, and Load.
func _boat_panel(s: Dictionary) -> void:
	Voyages.ready()
	var p := boat_plan_now()
	var tid := int(s.get("town", 0))
	var B: Dictionary = Voyages.cfg.boats[p.boat]
	var head := GameUI.style_label(Label.new(), "heading")
	head.text = "Found a town by boat"
	picker_box.add_child(head)
	var how := GameUI.style_label(Label.new(), "quiet")         # overnight 4: how it goes, in one line
	how.text = str(Founding.cfg().get("how", {}).get("line", "How: choose a boat and what it carries, press Load, then Build > Well on a spring of a charted island."))
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	how.custom_minimum_size.x = 320
	how.name = "HowToFound"
	picker_box.add_child(how)
	var again := func(): _fill_service_popup(s)
	if not boat_load.is_empty():
		var lt := GameUI.style_label(Label.new(), "text")
		lt.text = "Loaded: %s.\nNow choose Build, then Well, and click a spring where the new town shall stand. The boat sails there." % [Voyages.words(str(boat_load.boat), boat_load.cargo, int(boat_load.settlers))]
		picker_box.add_child(lt)
		GameUI.style_button(_button(picker_box, " Unload the boat ", "Nothing has left the town yet; this only empties the boat.", func():
			boat_load = {}
			again.call())).name = "BoatUnload"
		return
	var names: Array = Voyages.cfg.boats.keys()
	var bb := GameUI.style_button(_button(picker_box, " Boat: %s (holds %d, takes %d settler famil%s) " % [str(B.name), int(B.hold), int(B.seats), "y" if int(B.seats) == 1 else "ies"], "Press for the next kind of boat.", func():
		p.boat = names[(names.find(p.boat) + 1) % names.size()]
		again.call()))
	bb.name = "BoatKind"
	bb.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var rows := []
	for g in Voyages.cfg.cargo:
		rows.append([g, str(Voyages.cfg.cargo[g].name).left(1).to_upper() + str(Voyages.cfg.cargo[g].name).substr(1), int(p.cargo.get(g, 0)), int(Voyages.cfg.step[g])])
	rows.append(["settlers", "Settler families", int(p.settlers), 1])
	for r in rows:
		var row := HBoxContainer.new()
		picker_box.add_child(row)
		var change := func(by: int):
			if str(r[0]) == "settlers":
				p.settlers = clampi(int(p.settlers) + by, 0, int(B.seats))
			else:
				p.cargo[r[0]] = maxi(0, int(p.cargo.get(r[0], 0)) + by)
			again.call()
		GameUI.style_button(_button(row, " − ", "Less.", change.bind(-int(r[3])))).name = "Less_" + str(r[0])
		GameUI.style_button(_button(row, " + ", "More.", change.bind(int(r[3])))).name = "More_" + str(r[0])
		var lab := GameUI.style_label(Label.new(), "text")
		lab.text = " %s: %d" % [str(r[1]), int(r[2])]
		row.add_child(lab)
	var why := Voyages.cannot(str(p.boat), p.cargo, int(p.settlers), Towns.book(tid), jobless_homes(tid).size())
	var F: Dictionary = Founding.cfg()
	var st := GameUI.style_label(Label.new(), "text")
	st.text = "Hold: %d of %d units. Costs %d coin now.\nA new town's site wants %d stone and %d coin.%s" % [Voyages.units(p.cargo), int(B.hold), Voyages.coin_needed(p.cargo), int(F.stone), int(F.coin), "" if why == "" else "\n" + why]
	picker_box.add_child(st)
	var lb := GameUI.style_button(_button(picker_box, " Load the boat ", "Then choose where it lands: build a well on a spring, on this island or another.", func():
		var lw := load_boat(s)
		if lw != "" and game_ui:
			game_ui.toast(lw)
		elif game_ui:
			game_ui.toast("The boat is loaded. Now choose Build, then Well, and click a spring where the new town shall stand.")
		again.call()))
	lb.name = "BoatLoad"
	lb.disabled = why != ""


## One day at every construction site (T2): carriers bring stone and coin from the town that
## founds it (out of that town's own stock and purse, F1); a finished site becomes a town.
## Returns what happened, in words ("" = nothing).
func sites_day() -> String:
	var said := ""
	for s in services:
		if not s.has("site"):
			continue
		var from := int(s.site.get("from", 0))
		var fb := Towns.book(from)
		if bool(s.site.get("boat", false)):                      # J3: a site supplied by boat; nothing is carried along lanes
			if not Voyages.list.any(func(v): return (v.site as Vector2).distance_to(s.at) < 0.5):
				var bw := Founding.wants(s.site)
				said = "The new town's site waits for a boat: it still wants %d stone and %d coin. Load one at a dock of %s." % [int(bw.stone), int(bw.coin), str(fb.name)]
			continue
		var conn := site_connected(s)
		var can_stone := int(fb.stock.get("stone", 0))             # C1: the stone goes with what the day's carrying left over
		if conn and not carry_tally(from).is_empty():
			can_stone = Carrying.site_units(carry_tally(from), can_stone, "stone")
		var got := Founding.deliver(s.site, can_stone, int(fb.purse), conn)
		Origins.pour(Origins.spend(fb, int(got.stone)), Origins.heap(s.site))   # M1: the site's stone keeps its origin
		fb.stock["stone"] = int(fb.stock.get("stone", 0)) - int(got.stone)
		fb.purse = int(fb.purse) - int(got.coin)
		Records.note(int(fb.id), "stone", "founding_out", int(got.stone))
		Records.note(int(fb.id), "coin", "founding_out", int(got.coin))
		if not conn:
			said = "The new town's site is waiting: no lane joins it to %s. Draw one with Roads." % (str(fb.name) if str(fb.name) != "" else "the town")
		elif Founding.done(s.site):
			var free := jobless_homes(from).size()
			s.erase("site")
			var nb := Towns.book(int(s.town))
			Founding.found(nb, free)
			Boatyard.found(boat_book(int(s.town)), "")
			said = "%s is founded! %d famil%s with no job will move there: approve plots round its well." % [str(nb.name) if str(nb.name) != "" else "A new town", int(nb.due), "y" if int(nb.due) == 1 else "ies"]
			_save_services()
			services_changed()
			refresh(false)
		else:
			var w := Founding.wants(s.site)
			said = "Carriers took %d stone and %d coin to the new town's site; it still wants %d stone and %d coin." % [int(got.stone), int(got.coin), int(w.stone), int(w.coin)]
	return said


## Settlers move to a new town while it has approved plots with room (T2). `usable`: the plots.
## They come from the town that founded it, and keep their new town from then on (F1).
func _move_settlers(usable: Array) -> void:
	if _replanned:
		return
	for new_id in Towns.ids():
		var nb := Towns.book(new_id)
		if int(nb.due) <= 0:
			continue
		var from := jobless_homes(int(nb.from))
		var slots := []
		for h in usable:
			if h.kind == "annex" or not Play.is_approved(h) or Play.plot_town(h) != new_id:
				continue
			var most := maxi(1, Households.family_floors(int(hh.get("house_level", {}).get(house_id(h), 1))))
			for f in range(int(Play.homes.get(Play.plot_id(h), 0)), mini(most, maxi(1, int(h.floors) - 1))):
				slots.append([(h.m as Vector2).distance_to(nb.at) + f * 6.0, Play.plot_id(h)])
		slots.sort_custom(func(a, b): return a[0] < b[0])
		var k := 0
		while int(nb.due) > 0 and k < slots.size() and k < from.size():
			if Founding.move(nb, Play.homes, from[k], slots[k][1]):
				Play.home_town[slots[k][1]] = new_id
				if not Play.homes.has(from[k]):
					Play.home_town.erase(from[k])
				note = "A family moved from %s to %s (%d moved, %d still to come)." % [str(Towns.book(int(nb.from)).name), str(nb.name), int(nb.moved), int(nb.due)]
				_arrive_refresh = true                              # their new house goes up in stages
			k += 1
		if from.is_empty() and int(nb.due) > 0:                   # nobody is free to go after all
			nb.due = 0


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


## The square a placed service stands on, `extra` metres larger all round, as four corners.
static func service_square(at: Vector2, extra := 0.0) -> Array:
	Households.ready()
	var r := float(Households.cfg.services.pad) + extra
	return [at + Vector2(-r, -r), at + Vector2(r, -r), at + Vector2(r, r), at + Vector2(-r, r)]


## The ground a placed thing keeps free of houses: its square, or for a town's well the whole piazza (W1).
static func service_keep(kind: String, at: Vector2, extra := 0.0, turn := 0) -> Array:
	if Towns.has_piazza(kind):
		return Towns.piazza(at, extra)
	var S: Dictionary = Households.cfg.services.get(kind, {})
	if S is Dictionary and S.has("half"):                       # a whole building (B1): its own footprint, [half wide, half deep]
		var hx := float(S.half[turn % 2]) + extra               # issue 14: a quarter turn swaps width and depth
		var hz := float(S.half[(turn + 1) % 2]) + extra
		return [at + Vector2(-hx, -hz), at + Vector2(hx, -hz), at + Vector2(hx, hz), at + Vector2(-hx, hz)]
	return service_square(at, extra)


## R8 (v1.180): does this kind turn itself to face a lane when placed beside one? Every placed building whose
## door side is given in data (services.<kind>.door), but not one that faces something else by rule.
static func faces_lane(kind: String) -> bool:
	var S: Dictionary = Households.cfg.services.get(kind, {})
	return face_on and S.has("door") and not S.has("sit") and not bool(S.get("shore", false)) and not S.has("near_kind") \
		and not Towns.is_well(kind) and not Towns.is_stall(kind) and not Towns.fronts(kind)


## Half its width and half its depth (a small thing on a pad: the pad).
static func svc_half(kind: String) -> Array:
	var S: Dictionary = Households.cfg.services.get(kind, {})
	return S.half if S.has("half") else [float(Households.cfg.services.pad), float(Households.cfg.services.pad)]


## R8: how far a placed thing is turned about the upright (radians), or NAN when it stands square to the map
## as before v1.180. `face` = the turn the game chose so its door looks at the lane; `turn` = quarter turns by hand.
static func svc_yaw(s: Dictionary) -> float:
	return float(s.face) + int(s.get("turn", 0)) * PI * 0.5 if s.has("face") else NAN


## A footprint turned to any angle: the corner (lx, lz) of the model goes to lx * (cos, -sin) + lz * (sin, cos).
static func turned_rect(at: Vector2, hx: float, hz: float, yaw: float) -> Array:
	var ux := Vector2(cos(yaw), -sin(yaw))
	var uz := Vector2(sin(yaw), cos(yaw))
	return [at - ux * hx - uz * hz, at + ux * hx - uz * hz, at + ux * hx + uz * hz, at - ux * hx + uz * hz]


## The ground a placed thing stands on or keeps clear, as it stands (turned or not).
static func service_shape(s: Dictionary, extra := 0.0) -> Array:
	if str(s.kind) == "dockhouse" and s.has("dir"):           # H3: its own footprint, out from where it joins
		return dockhouse_rect(s, extra)
	if str(s.kind) == "quay":                                 # Q1: (its whole outline: service_shapes)
		return service_square(s.pts[0], extra)
	if str(s.kind) == "pier":                                 # plan H1: a drawn pier keeps only its start on the shore clear
		return service_square(s.at, extra)
	if s.has("face"):
		var hf := svc_half(str(s.kind))
		return turned_rect(s.at, float(hf[0]) + extra, float(hf[1]) + extra, svc_yaw(s))
	return service_keep(str(s.kind), s.at, extra, int(s.get("turn", 0)))


## Q1: the same as one or more shapes: a quay's outline has bays in it, so it comes in pieces.
static func service_shapes(s: Dictionary, extra := 0.0) -> Array:
	if str(s.kind) == "quay" and s.has("poly"):
		return Quay.parts(s.poly, extra)
	if not (s.get("land", []) as Array).is_empty():           # G5: the slope from the land up to a breakwall
		return [service_shape(s, extra), s.land]
	return [service_shape(s, extra)]


## Houses keep clear of placed services (v1.57): the plots without those a service stands on
## (within services.clear metres) and without the pieces added to them; "owner" numbers are
## moved to match. The list handed in is not changed.
func _keep_clear(list: Array) -> Array:
	blocked = 0
	var gone := {}
	for i in list.size():                                    # plan G1: ground left bare by hand is no plot
		if bool(list[i].get("bare", false)):
			gone[i] = true
	if (services.is_empty() or not keep_clear) and gone.is_empty():
		return list
	var squares := []
	if keep_clear:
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


## Metres from a house to the sea (INF if there is none within trades.json -> boats.search),
## found by looking outward in rings for ground under the water. Kept per plan.
var _shore_at := {}
var _shore_pads := 0
func shore_dist(h: Dictionary) -> float:
	var id := house_id(h)
	if _shore.has(id):
		return _shore[id]
	var d := INF
	if land == "valley" or land == "island":
		var pk := hash([Levelling.pads, Levelling.on, hill])       # v1.278: the same spot is as far from the sea as before, until ground is levelled
		if pk != _shore_pads:
			_shore_pads = pk
			_shore_at = {}
		if _shore_at.has(h.m):
			d = _shore_at[h.m]
		else:
			var sp = shore_point(h.m)
			if sp != null:
				d = (sp as Vector2).distance_to(h.m)
			_shore_at[h.m] = d
	_shore[id] = d
	return d


## Metres from a spot to the edge of the nearest area of each island resource the trades ask
## for (A1): {"woods": m, "stone": m}; 0 inside the area. {} on grounds with no such areas.
static func near_dists(at: Vector2) -> Dictionary:
	var out := {}
	if land != "island":
		return out
	for r in Island.resources():
		var d := maxf(0.0, (r.at as Vector2).distance_to(at) - float(r.radius))
		if not out.has(r.kind) or d < float(out[r.kind]):
			out[r.kind] = d
	return out


static var harbour := {}                     # data/harbour.json (B1)

static func harbour_cfg() -> Dictionary:
	if harbour.is_empty():
		harbour = JSON.parse_string(FileAccess.get_file_as_string("res://data/harbour.json"))
	return harbour


## A house's distances, with whether a dock or slipway is near enough to land its catch (B1).
## On grounds other than the island the question is not asked.
func _near_with_landing(h: Dictionary) -> Dictionary:
	var out: Dictionary = (h.get("near", {}) as Dictionary).duplicate()
	if land != "island":
		return out
	var ok := false
	for s in services:
		if str(s.kind) in ["dock", "slipway", "pier"] and (s.at as Vector2).distance_to(h.m) <= float(harbour_cfg().landing_within):
			ok = true
	out["landing"] = ok
	return out


## The water's edge nearest a click, for harbour pieces (B1): {"ok", "at": Vector2 on the shore,
## "dir": the way out to sea} or {"ok": false}. Looks along the slope both ways from the click.
func shore_snap(at: Vector2) -> Dictionary:
	var H := harbour_cfg()
	var best := {"ok": false}
	var bd := float(H.snap)
	for k in 24:
		var d := Vector2(cos(TAU * k / 24.0), sin(TAU * k / 24.0))
		var prev := height(at.x, at.y)
		var r := 0.5
		while r <= float(H.snap):
			var q := at + d * r
			var y := height(q.x, q.y)
			if (prev > 0.0) != (y > 0.0):
				if r < bd:
					bd = r
					var t := prev / (prev - y) if absf(prev - y) > 1e-6 else 0.5
					best = {"ok": true, "at": at + d * (r - 0.5 + 0.5 * t)}
				break
			prev = y
			r += 0.5
	if not best.ok:
		return best
	var p: Vector2 = best.at
	var qn := quays().seaward(p)
	if qn != Vector2.ZERO:                                    # Q1: square to a quay's edge
		best["dir"] = qn
		return best
	var g := Vector2(height(p.x - 2.0, p.y) - height(p.x + 2.0, p.y), height(p.x, p.y - 2.0) - height(p.x, p.y + 2.0))
	best["dir"] = g.normalized() if g.length() > 1e-5 else Vector2(1, 0)       # downhill = out to sea
	return best


## How long a dock is, shore to the end of its head (B1).
static func dock_length() -> float:
	PropKit.ready()                                           # D3: a loaded save with a pier on a quay asks before anything is drawn
	var D: Dictionary = harbour_cfg().dock
	var z := 0.0
	for c in D.chain:
		z += float(PropKit.pieces[c[0]].length_m)
	return z + float(PropKit.pieces[D.head[0]].get("length_m", 4.8))


## A town's construction site (T2): the piazza staked out, the well-shaft begun under a wooden
## tripod, and the stone that has been carried there in a heap. Drawn by code.
func _draw_town_site(root: Node3D, s: Dictionary, mb: MeshBuilder) -> void:
	var o := root.position
	var r := Towns.radius_at(s.at)
	if bool(Founding.cfg().get("kit", true)):                 # F4: the Blender-made site (stakes and rope, the shaft, stone, the coin chest)
		PropKit.ready()
		for k in 16:
			var a0 := TAU * k / 16.0
			var a1 := TAU * (k + 1) / 16.0
			var q0: Vector2 = (s.at as Vector2) + Vector2.from_angle(a0) * r
			var q1: Vector2 = (s.at as Vector2) + Vector2.from_angle(a1) * r
			var dq := (q1 - q0).normalized()
			var yaw := rad_to_deg(atan2(-dq.y, dq.x))
			var y0s := (height(q0.x, q0.y) if hill else 0.0) - root.position.y
			var y1s := (height(q1.x, q1.y) if hill else 0.0) - root.position.y
			PropKit.add(root, "townsite_stake", Vector3(q0.x - o.x, y0s, q0.y - o.z), yaw, "Stake")
			var rope := PropKit.add(root, "townsite_stake", Vector3(q0.x - o.x, y0s, q0.y - o.z), yaw, "Rope")
			if rope:                                              # the rope runs to the next stake, up or down the slope with it
				rope.scale = Vector3(q0.distance_to(q1) / 3.7, 1.0, 1.0)
				rope.rotation.z = atan2(y1s - y0s, q0.distance_to(q1))
		PropKit.add(root, "townsite_shaft", Vector3.ZERO, 0.0)
		var want := maxi(1, int(Founding.cfg().stone))
		var have_s := int(s.site.stone)
		if have_s > 0:
			var hp := Vector2(4.6, 2.4)
			PropKit.add(root, "townsite_stone", Vector3(hp.x, (height(s.at.x + hp.x, s.at.y + hp.y) if hill else 0.0) - root.position.y, hp.y), 20.0, "Heap1" if have_s * 3 <= want else ("Heap2" if have_s * 3 <= want * 2 else "Heap3"))
		if int(s.site.coin) > 0:
			var cp := Vector2(-3.2, 3.4)
			PropKit.add(root, "townsite_coin", Vector3(cp.x, (height(s.at.x + cp.x, s.at.y + cp.y) if hill else 0.0) - root.position.y, cp.y), -25.0)
		return
	var wood := Color(0.52, 0.38, 0.24)
	var stone := Color(0.70, 0.67, 0.61)
	for k in 16:                                              # stakes round the piazza to be
		var q: Vector2 = (s.at as Vector2) + Vector2.from_angle(TAU * k / 16.0) * r
		mb.box("wood", _g3(q, 0.45), Vector3(0.1, 0.9, 0.1), Basis.IDENTITY, wood)
	for k in 10:                                              # the well-shaft: a ring of rough blocks
		var a := TAU * k / 10.0
		mb.box("stone", o + Vector3(cos(a) * 1.1, 0.2, sin(a) * 1.1), Vector3(0.55, 0.5, 0.4), Basis(Vector3.UP, -a + PI / 2), stone.darkened(0.05 * (k % 3)))
	for k in 3:                                               # tripod with a bucket rope
		var a2 := TAU * k / 3.0 + 0.4
		var foot := Vector3(cos(a2) * 1.7, 0.0, sin(a2) * 1.7)
		var top := Vector3(0, 3.2, 0)
		var dirv := (top - foot).normalized()
		var bas := Basis(Quaternion(Vector3.UP, dirv))
		mb.box("wood", o + (foot + top) * 0.5, Vector3(0.12, foot.distance_to(top), 0.12), bas, wood)
	mb.box("wood", o + Vector3(0, 2.0, 0), Vector3(0.03, 2.4, 0.03), Basis.IDENTITY, Color(0.75, 0.68, 0.5))
	var have := int(s.site.stone)                              # the stone carried so far, stacked beside it
	for k in have:
		var col := k % 4
		var row := k / 4
		mb.box("stone", o + Vector3(3.2 + col * 0.62, 0.2 + row * 0.42, 1.5 + (row % 2) * 0.15), Vector3(0.58, 0.4, 0.5), Basis(Vector3.UP, 0.08 * ((k * 7) % 5 - 2)), stone.lightened(0.04 * (k % 3)))
	for k in 4:                                               # planks and a barrow's worth of timber
		mb.box("wood", o + Vector3(-3.4, 0.08 + k * 0.09, -1.0 + k * 0.12), Vector3(2.6, 0.07, 0.28), Basis(Vector3.UP, 0.5 + 0.06 * k), wood.lightened(0.1))


## A harbour piece (B1): the kit pieces of a dock, a slipway or a dockhouse, facing the sea, all
## at the same deck height above the water.
## L4 (v1.221): a breakwall as grey boxes, one a straight run, from below the sea bed to above_water over the sea.
var walls_store: Node3D = null              # S4: holds them, never shown itself
var walls_laid := {}                        # S4: a breakwall in stone -> [its parts, its corners]

func _draw_breakwall(root: Node3D, s: Dictionary) -> void:
	Breakwall.ready()
	root.position = Vector3.ZERO
	if StoneRun.on("stone") and StoneWall.on and (s.pts as Array).size() > 1:   # S4: in stone and boulders
		var line := PackedVector2Array(s.pts)
		var joined := [false, false]
		for o in services:
			if str(o.kind) == "breakwall" and o.has("pts") and o != s:
				for e in 2:
					var at: Vector2 = line[0] if e == 0 else line[line.size() - 1]
					if Breakwall.dist(o.pts, at) < float(Breakwall.cfg.width) * 0.6:
						joined[e] = true
		var others := services.filter(func(o): return str(o.kind) == "breakwall" and o.has("pts")).map(func(o): return o.pts)
		var way := {}                                             # G5: its slope down to the land
		for e in breakwalls().all():
			if e[0] == s:
				way = e[1]
		var key := hash([line, joined, others, StoneWall.style, way.get("line"), way.get("ys"), way.get("side")])  # laid once, then copied (the copy shares the stones), until it or a wall near it changes
		if not walls_laid.has(key):
			for k in walls_laid.keys():                        # one that has gone or changed
				if not others.has(walls_laid[k][1]) or walls_laid[k][1] == s.pts:
					walls_laid[k][0].free()
					walls_laid.erase(k)
			var laid := Node3D.new()
			_hold_laid().add_child(laid)
			walls_laid[key] = [laid, s.pts]
			var side := float(way.side) if not way.is_empty() else wall_side(line)
			BreakwallStone.ready()
			BreakwallStone.draw(laid, line, float(Breakwall.cfg.width) * 0.5, float(Breakwall.cfg.above_water), func(p: Vector2) -> float: return height(p.x, p.y),
				side, joined, StoneWall.tint(Origins.colour(Origins.of_island(isle_name(line[0])))), _floor_mat(int(BreakwallStone.cfg.paving_level), true, str(BreakwallStone.cfg.paving), false, {"at": line[0]}), way, func(p: Vector2) -> bool: return not quays().at(p, 0.5).is_empty() or plots.lane_at(p) != 0)
		root.add_child((walls_laid[key][0] as Node3D).duplicate())
		return
	var mat := StandardMaterial3D.new()
	var c: Array = Breakwall.cfg.colour
	mat.albedo_color = Color(c[0], c[1], c[2])
	mat.roughness = 1.0
	var pts: Array = s.pts
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var len := a.distance_to(b)
		if len < 0.01:
			continue
		var low := 0.0
		for k in 5:
			var q := a.lerp(b, k / 4.0)
			low = minf(low, height(q.x, q.y))
		var top := float(Breakwall.cfg.above_water)
		var bot := low - 0.5
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(float(Breakwall.cfg.width), top - bot, len + float(Breakwall.cfg.width) * (1.0 if i < pts.size() - 2 else 0.0))
		mi.mesh = bm
		mi.material_override = mat
		mi.name = "PLACEHOLDER_Breakwall_%d" % i
		var m := (a + b) * 0.5
		mi.position = Vector3(m.x, (top + bot) * 0.5, m.y)
		mi.rotation.y = atan2((b - a).x, (b - a).y)
		root.add_child(mi)


func _draw_harbour(root: Node3D, s: Dictionary) -> void:
	PropKit.ready()
	var H := harbour_cfg()
	var dir: Vector2 = s.get("dir", Vector2(1, 0))
	var deck := float(H.deck_above_water)
	root.position = Vector3(s.at.x, 0.0, s.at.y)
	root.rotation.y = atan2(dir.x, dir.y)                     # the pieces run out along their own +Z
	var what := str(Households.cfg.services[s.kind].harbour)
	var shafts := func(origin: Vector3, piles: Array) -> void:
		for p in piles:
			var top := origin + Vector3(p[0], p[1], p[2])
			var w: Vector3 = root.transform * top
			var bed := maxf(height(w.x, w.z), float(H.bed_floor))
			var sh := PropKit.add(root, "dock_pile_shaft", top, 0.0)
			if sh:
				sh.scale = Vector3(1.0, maxf(0.1, top.y - bed), 1.0)
				if bed < -0.05:
					sh.add_to_group("sea_pile")                 # the foam round pier legs (scripts/sea_wash.gd)
	if what == "boatyard" and (Households.cfg.services[s.kind].get("props", []) as Array).size() > 0 and not flag("--boatyardbox"):   # Z2/Z3: the placeholder models, the ramp and rails by code
		var SB: Dictionary = Households.cfg.services[s.kind]
		var lv := 2 if flag("--boatyard2") else int(s.get("level", 1))
		for pr in SB.props:
			var lp := Vector3(float(pr.at[0]), 0.0, float(pr.at[2]))
			var w: Vector3 = root.transform * lp
			lp.y = maxf(height(w.x, w.z), 0.2)
			var v := str(pr.get("variant", ""))
			if pr.has("variant_by_level"):
				v = str(pr.variant_by_level[clampi(lv - 1, 0, (pr.variant_by_level as Array).size() - 1)])
			PropKit.add(root, str(pr.prop), lp, float(pr.get("yaw", 0)), v)
		_draw_slip(root, s, SB.slip)
		return
	if what == "boatyard":                                    # S3: PLACEHOLDER in code: a dark box on the shore and a plain ramp into the sea
		Boatyard.ready()
		var BX: Dictionary = Boatyard.cfg.box
		var box := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(float(BX.size[0]), float(BX.size[1]), float(BX.size[2]))
		box.mesh = bm
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color(BX.colour[0], BX.colour[1], BX.colour[2])
		bmat.roughness = 1.0
		box.material_override = bmat
		box.name = "PLACEHOLDER_BoatyardBox"
		var w0: Vector3 = root.transform * Vector3(0, 0, -float(BX.back))
		box.position = Vector3(0, maxf(height(w0.x, w0.z), 0.3) + float(BX.size[1]) * 0.5 - 0.3, -float(BX.back))
		root.add_child(box)
		var ramp := MeshInstance3D.new()
		var rm2 := BoxMesh.new()
		rm2.size = Vector3(float(BX.ramp[0]), float(BX.ramp[1]), float(BX.ramp[2]))
		ramp.mesh = rm2
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(BX.ramp_colour[0], BX.ramp_colour[1], BX.ramp_colour[2])
		rmat.roughness = 1.0
		ramp.material_override = rmat
		ramp.name = "PLACEHOLDER_BoatyardRamp"
		ramp.position = Vector3(0, 0.05, float(BX.ramp[2]) * 0.5 - 1.5)
		ramp.rotation.x = 0.13                                  # down into the sea
		root.add_child(ramp)
		return
	var joined := func(zc: float) -> bool:                    # plan H1: does a pier leave this 2.4 m of walkway? Then no rail there
		var w: Vector3 = root.transform * Vector3(0, 0, zc)
		for o in services:
			if str(o.kind) == "pier" and o != s and (o.at as Vector2).distance_to(Vector2(w.x, w.z)) < 1.6:
				return true
		return false
	if what == "pier":                                        # plan H1: a drawn pier: walkway pieces along its line, then the head
		Piers.ready()
		var zp := 0.0
		if str(s.get("from", "shore")) == "shore" and quays().at(s.at, 0.8).is_empty():   # (a quay's own edge carries it)
			PropKit.add(root, "dock_abutment", Vector3(0, deck, 0), 0.0)
		var kp := 0
		var first := true
		for c in Piers.chain(int(s.get("n", 1))):
			var id := "dock_walk_4800" if int(c) == 2 else "dock_walk_2400"
			var v: String = ["A", "B", "C"][(kp + int(absf(s.at.x) * 3.0) + int(absf(s.at.y) * 5.0)) % 3]
			PropKit.add(root, id, Vector3(0, deck, zp), 0.0, v)
			shafts.call(Vector3(0, deck, zp), PropKit.pieces[id].variants[v].get("piles", []))
			if bool(Piers.cfg.rails):
				for j in int(c):
					if not joined.call(zp + 2.4 * j + 1.2):
						PropKit.add(root, "dock_rail_2400", Vector3(0, deck, zp + 2.4 * j), 0.0, "Start" if first else "Run")
						first = false
					else:
						first = true
			zp += 2.4 * int(c)
			kp += 1
		PropKit.add(root, H.dock.head[0], Vector3(0, deck, zp), 0.0, H.dock.head[1])
		shafts.call(Vector3(0, deck, zp), PropKit.pieces[H.dock.head[0]].get("piles", []))
		return
	if what == "dock":
		var z := 0.0
		PropKit.add(root, "dock_abutment", Vector3(0, deck, 0), 0.0)
		var k := 0
		for c in H.dock.chain:
			var info: Dictionary = PropKit.pieces[c[0]]
			PropKit.add(root, c[0], Vector3(0, deck, z), 0.0, c[1])
			shafts.call(Vector3(0, deck, z), info.variants[c[1]].get("piles", []))
			if bool(H.dock.rails):
				var steps := int(round(float(info.length_m) / 2.4))
				for j in steps:
					if joined.call(z + 2.4 * j + 1.2):
						continue
					PropKit.add(root, "dock_rail_2400", Vector3(0, deck, z + 2.4 * j), 0.0, "Start" if k == 0 and j == 0 else "Run")
			if (H.dock.lamp_at as Array).has(float(k)) or (H.dock.lamp_at as Array).has(k):
				PropKit.add(root, "dock_lamp", Vector3(0, deck, z + 1.2), 0.0)
			z += float(info.length_m)
			k += 1
		PropKit.add(root, H.dock.head[0], Vector3(0, deck, z), 0.0, H.dock.head[1])
		shafts.call(Vector3(0, deck, z), PropKit.pieces[H.dock.head[0]].get("piles", []))
	elif what == "slipway":
		var slip := PropKit.add(root, "slipway", Vector3(0, deck, 0), 0.0)
		if ramps_on and StoneRun.on("stone") and slip:            # (R1: its stones as warm as the paving it joins, so wet stone shows dark)
			_warm_setts(slip)
		if ramps_on and StoneRun.on("stone") and StoneWall.on and hill:   # W2
			_ramp_new(root, s, deck)
		elif ramps_on:
			_ramp_stone(root, deck)
		if land == "island" and hill:                             # R1: the sea washes up it
			var SI: Dictionary = PropKit.pieces.get("slipway", {})
			RampWash.add(root, deck, tan(deg_to_rad(float(SI.get("slope_deg", 16.7)))), float(SI.get("length_m", 7.0)), calm_at((s.at as Vector2) + dir.normalized() * 7.0))
		if bool(H.slipway.boat) or not ramps_on:
			var boat := PropKit.add(root, "gozzo", Vector3(0, deck - 3.0 * tan(deg_to_rad(16.7)) + 0.05, 3.0), 0.0, "Beached")
			if boat:
				boat.rotation_degrees.x = 16.7
	elif what == "dockhouse":
		PropKit.add(root, "dockhouse", Vector3(0, 0, 0), 180.0, "Level%d" % clampi(int(s.get("level", 1)), 1, 5))


static var _setts_mat: StandardMaterial3D
func _warm_setts(slip: Node3D) -> void:
	for mi in slip.find_children("*", "MeshInstance3D", true, false) + ([slip] if slip is MeshInstance3D else []):
		for i in (mi as MeshInstance3D).mesh.get_surface_count():
			var m := (mi as MeshInstance3D).mesh.surface_get_material(i) as StandardMaterial3D
			if m == null or not m.resource_name.begins_with("Setts"):
				continue
			if _setts_mat == null:
				_setts_mat = m.duplicate()
				var c: Array = harbour_cfg().slipway.setts
				_setts_mat.albedo_color = Color(c[0], c[1], c[2])
			(mi as MeshInstance3D).set_surface_override_material(i, _setts_mat)


## W2: the paved run behind a ramp's top: to what it joins, or a plain landing back to where the ground meets it (steps down
## if it does not): {"line", "ys", "steps", "steps_from", "long", "end" or none}.
func _ramp_run(s: Dictionary) -> Dictionary:
	if not _runs.has(s.at):
		_runs[s.at] = _ramp_run_new(s)
	return _runs[s.at]


func _ramp_run_new(s: Dictionary) -> Dictionary:
	var j: Dictionary = ramp_joins().get(s.at, {})
	if not j.is_empty():
		return j
	var C := RampJoin.cfg()
	var SL: Dictionary = harbour_cfg().slipway
	var deck := float(harbour_cfg().deck_above_water) - 0.05
	var d: Vector2 = s.dir
	var side := d.orthogonal() * float(C.half)
	var back := 0.0
	var met := false
	var on_quay := quays().at((s.at as Vector2) - d * 0.9, 0.3)
	if not on_quay.is_empty():                                # Q1: the quay is its landing: just up to the paving
		var run := quays().run_at(s.at)                          # (D3: where the edge bulges, as far in as its sides need)
		back = maxf(0.25, Quay.away(on_quay.poly, s.at) + 0.2) + (float(Quay.beside(run[0], run[1], float(C.half) * 2.0)[3]) if not run.is_empty() else 0.0)
		met = true
	while not met and back < float(SL.landing_max):
		var low := INF
		for q: float in [-1.0, 0.0, 1.0]:
			var p: Vector2 = (s.at as Vector2) - d * (back + 0.5) + side * q
			low = minf(low, height_raw(p.x, p.y))
		if low >= deck - 0.1:
			met = true
			break
		back += 0.5
	back = maxf(back, 0.25 if not on_quay.is_empty() else 1.0)
	var steps := 0
	var y1 := deck
	if not met:
		var p: Vector2 = (s.at as Vector2) - d * back
		steps = clampi(roundi((deck - height_raw(p.x, p.y)) / float(C.step_rise)), 0, 12)
		y1 = deck - steps * float(C.step_rise)
	var a: Vector2 = (s.at as Vector2) + d * float(C.start)
	var flat := back + float(C.start)
	var long := flat + steps * float(C.step_tread)
	var line := RampJoin.even(PackedVector2Array([a, a - d * long]), 0.3)
	var ys := PackedFloat32Array()
	for i in line.size():
		ys.append(deck if line[i].distance_to(a) <= flat else lerpf(deck, y1, (line[i].distance_to(a) - flat) / maxf(0.01, long - flat)))
	return {"kind": "ground", "line": line, "ys": ys, "steps": steps, "steps_from": flat, "steps_to": long, "long": long, "y0": deck, "y2": y1}


var ramps_laid := {}                        # W2: a ramp's stonework: its spot -> [what it was laid for, its parts at the origin]
func _ramp_new(root: Node3D, s: Dictionary, deck: float) -> void:
	ramp_joins()                                               # (empties the runs if something about them changed)
	var r := _ramp_run(s)
	var near := []
	for i in range(0, (r.line as PackedVector2Array).size(), 3):
		near.append(snappedf(height_raw(r.line[i].x, r.line[i].y), 0.02))
	var key := hash([r, s.dir, near, StoneWall.style])
	if ramps_laid.has(s.at) and ramps_laid[s.at][0] != key:
		ramps_laid[s.at][1].free()
		ramps_laid.erase(s.at)
	if not ramps_laid.has(s.at):
		var node := Node3D.new()
		_hold_laid().add_child(node)
		ramps_laid[s.at] = [key, node]
		_lay_ramp(node, s, r, deck)
	var copy: Node3D = (ramps_laid[s.at][1] as Node3D).duplicate()
	copy.name = "RampStone"
	root.add_child(copy)
	copy.transform = root.transform.affine_inverse()            # (it is laid in the map's own metres)
	root.set_meta("landing_back", float(r.long))
	root.set_meta("landing_met", str(r.kind) != "ground" or int(r.steps) == 0)


func _lay_ramp(node: Node3D, s: Dictionary, r: Dictionary, deck: float) -> void:
	LaneStone.ready()
	BreakwallStone.ready()
	var C := RampJoin.cfg()
	var hw := RampJoin.half_of(r)
	var line: PackedVector2Array = r.line
	var ys: PackedFloat32Array = r.ys
	var n := line.size()
	var isle := isle_name(s.at)
	var tint := StoneWall.tint(Origins.colour(Origins.of_island(isle)))
	var ground := func(p: Vector2) -> float: return height_raw(p.x, p.y)
	var poly: PackedVector2Array = s.get("poly", PackedVector2Array())   # D3: a quay's way: steps may stand on its paving, and what lies level on that is not laid again
	var paved := func(p: Vector2) -> bool: return not poly.is_empty() and Geometry2D.is_point_in_polygon(p, poly)
	var sw := StoneWall.new(hash([(s.at as Vector2).snapped(Vector2(0.01, 0.01)), "ramp"]))
	sw.datum = _rows_from(s.at)
	sw.few = int(LaneStone.cfg.few)
	sw.wet_y = float(BreakwallStone.cfg.wet)
	sw.wet_dark = float(BreakwallStone.cfg.wet_dark)
	var foot := LaneStone.Foot.new(ground)
	var mb := MeshBuilder.new()
	var nrm := PackedVector2Array()
	var cum := PackedFloat32Array([0.0])
	for i in n:
		nrm.append((line[mini(i + 1, n - 1)] - line[maxi(i - 1, 0)]).normalized().orthogonal())
		if i > 0:
			cum.append(cum[i - 1] + line[i].distance_to(line[i - 1]))
	var at_s := func(d: float) -> Array:                       # [place, sideways] at so many metres along
		var i := clampi(cum.bsearch(d), 1, n - 1)
		var u := clampf((d - cum[i - 1]) / maxf(0.001, cum[i] - cum[i - 1]), 0.0, 1.0)
		return [line[i - 1].lerp(line[i], u), nrm[i - 1].lerp(nrm[i], u).normalized()]
	var steps := int(r.steps)
	var from := float(r.steps_from)
	var y0 := float(r.y0)
	var to := float(r.steps_to)
	var y2 := float(r.y2)
	for i in n - 1:                                            # the cobbled top, before and after the steps
		if steps > 0 and cum[i] > from - 0.01 and cum[i + 1] < to + 0.01:
			continue
		var a := line[i]
		var b := line[i + 1]
		var na := nrm[i] * hw
		var nb := nrm[i + 1] * hw
		var ya := ys[i]
		var yb := ys[i + 1]
		if steps > 0 and cum[i] < from - 0.01 and cum[i + 1] > from:
			var e: Array = at_s.call(from)
			b = e[0]
			nb = e[1] * hw
			yb = y0
		elif steps > 0 and cum[i] >= from - 0.01:
			var e: Array = at_s.call(to)
			a = e[0]
			na = e[1] * hw
			ya = y2
		if maxf(ya, yb) < deck + 0.012 and paved.call(a - na) and paved.call(a + na) and paved.call(b - nb) and paved.call(b + nb):
			continue
		var along := Vector3(b.x - a.x, yb - ya, b.y - a.y)
		var up := Vector3(na.x, 0, na.y).cross(along).normalized()
		mb.quad("cobble", _v3(a - na, ya + 0.05), _v3(a + na, ya + 0.05), _v3(b + nb, yb + 0.05), _v3(b - nb, yb + 0.05), up if up.y > 0.0 else -up)
	var St: Dictionary = LaneStone.cfg.stairs
	if steps > 0:
		var tread := (to - from) / steps
		var rise := (y2 - y0) / steps
		for k in steps:
			var e0: Array = at_s.call(from + k * tread)
			var e1: Array = at_s.call(from + (k + 1) * tread)
			sw.step(e0[0], e0[1], e1[0], e1[1], hw, y0 + (k + 0.5) * rise + 0.05, rise, tint, St, k)
		var lip: Array = at_s.call(from if rise < 0.0 else to)   # the edge of the paving above the top step
		var t := (line[n - 1] - line[n - 2]).normalized() * (1.0 if rise < 0.0 else -1.0)
		sw.row(lip[0] - lip[1] * hw, lip[0] + lip[1] * hw, maxf(y0, y2) + 0.055, t, tint, float(St.lip_depth), absf(rise) * 0.5 + 0.12, St.length, [St.uneven_edge, St.uneven_top], 77)
	for sd: float in [1.0, -1.0]:                              # both sides, from over the ramp's top to the end
		var E := {"pts": PackedVector2Array(), "top": PackedFloat32Array(), "bot": PackedFloat32Array(), "kind": PackedInt32Array(), "face": 1.0}
		var on := PackedByteArray()                                # (which of its points stand on the quay's paving)
		for i in n:
			var p := line[i] + nrm[i] * hw * sd
			on.append(1 if paved.call(p) else 0)
			var g := minf(height_raw(p.x, p.y), minf(height_raw(p.x + nrm[i].x * sd * 0.4, p.y + nrm[i].y * sd * 0.4), ys[i]))
			if on[i] == 1:
				g = deck
			E.pts.append(p)
			E.top.append(ys[i] + 0.05 + (absf(y2 - y0) / maxi(1, steps) * 0.5 if steps > 0 and cum[i] > from - 0.05 and cum[i] < to + 0.05 else 0.0))
			E.bot.append(g - 0.4)
			if i < n - 1:
				E.kind.append(2 if ys[i] + 0.05 - g > float(LaneStone.cfg.wall_from) or ys[i + 1] - g > 0.3 else 1)
		var t3 := line[1] - line[0]
		E.face = 1.0 if Vector2(t3.y, -t3.x).dot(nrm[0] * sd) > 0.0 else -1.0
		_lane_runs(E, 0)
		var i := 0
		while i < n - 2 and on[i + 1] == 1 and ys[i + 1] < deck + 0.012:
			i += 1
		while i < n - 1:
			var j := i
			while j < n - 1 and E.kind[j] == E.kind[i] and on[j] == on[i]:
				j += 1
			lane_stone._run(sw, foot if on[i] == 0 else LaneStone.Foot.new(ground), E, i, j, E.kind[i], tint)
			i = j
	# the ramp's own body: upright stone sides and foot under the slab, a plain sheet below the stones
	var d: Vector2 = s.dir
	var SL: Dictionary = harbour_cfg().slipway
	var info: Dictionary = PropKit.pieces.get("slipway", {})
	var length := float(info.get("length_m", 7.0))
	var slope := tan(deg_to_rad(float(info.get("slope_deg", 16.7))))
	var bw := float(SL.solid_half)
	var out: Vector2 = d.orthogonal()
	var under := tint * 0.4
	under.a = 1.0
	var core := StandardMaterial3D.new()
	core.vertex_color_use_as_albedo = true
	core.vertex_color_is_srgb = true
	core.cull_mode = BaseMaterial3D.CULL_DISABLED
	core.roughness = 1.0
	var low := -float(BreakwallStone.cfg.stone_down)
	var top_at := func(z: float) -> float: return deck - z * slope - 0.03
	for sd: float in [1.0, -1.0]:
		var L := PackedVector2Array()
		var tp := PackedFloat32Array()
		var bt := PackedFloat32Array()
		for k in 15:
			var z := lerpf(0.2, length, k / 14.0)
			var p: Vector2 = (s.at as Vector2) + d * z + out * bw * sd
			L.append(p)
			tp.append(top_at.call(z))
			bt.append(minf(tp[k] - 0.1, maxf(height_raw(p.x, p.y) - 0.35, low)))
			if k > 0:
				var q := L[k - 1]
				var g0 := minf(height_raw(q.x, q.y), height_raw(p.x, p.y)) - 0.5
				var o := -out * sd * 0.12
				mb.quad("core", _v3(q + o, g0), _v3(p + o, g0), _v3(p + o, tp[k] - 0.05), _v3(q + o, tp[k - 1] - 0.05), Vector3(out.x * sd, 0, out.y * sd), under)
		sw.wall(L, bt, tp, (1.0 if Vector2(d.y, -d.x).dot(out * sd) > 0.0 else -1.0), tint, false, 0.0, Callable(), 0.4)
		# the landing's front beside the slab
		var f0: Vector2 = line[0] + out * hw * sd
		var f1: Vector2 = line[0] + out * (bw - 0.1) * sd
		var fb := maxf(minf(height_raw(f0.x, f0.y), height_raw(f1.x, f1.y)) - 0.4, low)
		var ft := f1 - f0
		sw.wall(PackedVector2Array([f0, f1]), PackedFloat32Array([fb, fb]), PackedFloat32Array([ys[0] + 0.05, ys[0] + 0.05]), 1.0 if Vector2(ft.y, -ft.x).dot(d) > 0.0 else -1.0, tint, true, float(LaneStone.cfg.cap_depth), Callable(), 0.2)
	var e0: Vector2 = (s.at as Vector2) + d * length - out * bw
	var e1: Vector2 = (s.at as Vector2) + d * length + out * bw
	var eg := minf(height_raw(e0.x, e0.y), height_raw(e1.x, e1.y)) - 0.5
	mb.quad("core", _v3(e0, eg), _v3(e1, eg), _v3(e1, top_at.call(length) - 0.02), _v3(e0, top_at.call(length) - 0.02), Vector3(d.x, 0, d.y), under)
	var mi := MeshInstance3D.new()
	mi.name = "Paving"
	mi.mesh = mb.commit({"cobble": _floor_mat(int(LaneStone.cfg.paving_levels[3]), true, str(LaneStone.cfg.paving), false, {"at": s.at}), "core": core})
	node.add_child(mi)
	foot.commit(node, sw, tint)
	sw.commit(node, Vector3.ZERO, 32.0)


## Where stonework that is laid once and then copied is kept (never shown itself).
func _hold_laid() -> Node3D:
	if walls_store == null:
		walls_store = Node3D.new()
		walls_store.name = "BreakwallsLaid"
		walls_store.visible = false
		add_child(walls_store)
	return walls_store


## R9 (v1.181): the stone a boat ramp stands on, drawn in the ramp's own frame (z runs out to sea from its top).
## Under the slab: rubble down to the beach and the sea bed on both sides and at the foot, leaning out a little,
## with a pale stone band, as under the houses. Behind the top: a paved landing, level with it, back to where
## the ground comes up to meet it; built up in rubble where the ground is lower; ending in steps if the ground
## is not met within landing_max. Numbers: harbour.json slipway.
func _ramp_stone(root: Node3D, deck: float) -> void:
	var SL: Dictionary = harbour_cfg().slipway
	var info: Dictionary = PropKit.pieces.get("slipway", {})
	var length := float(info.get("length_m", 7.0))
	var slope := tan(deg_to_rad(float(info.get("slope_deg", 16.7))))
	var bed_floor := float(harbour_cfg().bed_floor)
	var ground := func(lx: float, lz: float) -> float:
		var w: Vector3 = root.transform * Vector3(lx, 0, lz)
		return maxf(height(w.x, w.z), bed_floor)
	var mb := MeshBuilder.new()
	var band := Color(0.78, 0.75, 0.69)
	var bh := float(SL.get("band_h", 0.18))
	# one upright piece of wall from (x0, z0) to (x1, z1), its top at t0 / t1, facing `out`; down into the ground
	var wall := func(x0: float, z0: float, x1: float, z1: float, t0: float, t1: float, out: Vector3) -> void:
		var g0: float = minf(ground.call(x0 + out.x * 0.4, z0 + out.z * 0.4), ground.call(x0, z0)) - 0.4
		var g1: float = minf(ground.call(x1 + out.x * 0.4, z1 + out.z * 0.4), ground.call(x1, z1)) - 0.4
		if g0 >= t0 - 0.02 and g1 >= t1 - 0.02:
			return
		g0 = minf(g0, t0 - 0.02)
		g1 = minf(g1, t1 - 0.02)
		var l0: float = minf(float(SL.get("batter_max", 0.3)), float(SL.get("batter", 0.12)) * (t0 - g0))
		var l1: float = minf(float(SL.get("batter_max", 0.3)), float(SL.get("batter", 0.12)) * (t1 - g1))
		mb.quad("rubble", Vector3(x0, g0, z0) + out * l0, Vector3(x1, g1, z1) + out * l1, Vector3(x1, t1 - bh, z1) + out * 0.03, Vector3(x0, t0 - bh, z0) + out * 0.03, out)
		mb.quad("stone", Vector3(x0, t0 - bh, z0) + out * 0.05, Vector3(x1, t1 - bh, z1) + out * 0.05, Vector3(x1, t1, z1) + out * 0.05, Vector3(x0, t0, z0) + out * 0.05, out, band)
		mb.quad("stone", Vector3(x0, t0, z0), Vector3(x1, t1, z1), Vector3(x1, t1, z1) + out * 0.05, Vector3(x0, t0, z0) + out * 0.05, Vector3.UP, band)
	if bool(SL.get("solid", true)):
		var hw := float(SL.get("solid_half", 1.75))
		var top := func(z: float) -> float: return deck - z * slope - 0.04
		var z := 0.0
		while z < length - 0.001:
			var z2 := minf(z + 0.5, length)
			for sd: float in [1.0, -1.0]:
				wall.call(sd * hw, z, sd * hw, z2, top.call(z), top.call(z2), Vector3(sd, 0, 0))
			z = z2
		wall.call(-hw, length, hw, length, top.call(length), top.call(length), Vector3(0, 0, 1))
	if bool(SL.get("landing", true)):
		var lh := float(SL.get("landing_half", 2.5))
		var most := float(SL.get("landing_max", 8.0))
		var back := 0.0
		var met := false
		while back < most:                                      # back from the ramp's top until the ground comes up to it
			var low := minf(ground.call(0.0, -back - 0.5), minf(ground.call(-lh, -back - 0.5), ground.call(lh, -back - 0.5)))
			if low >= deck - 0.12:
				met = true
				break
			back += 0.5
		back = maxf(back, 0.5)
		var y := deck - 0.03
		mb.quad("cobble", Vector3(-lh, y, -back), Vector3(lh, y, -back), Vector3(lh, y, 0.6), Vector3(-lh, y, 0.6), Vector3.UP)
		var zb := -back
		while zb < 0.6 - 0.001:
			var zb2 := minf(zb + 0.5, 0.6)
			for sd: float in [1.0, -1.0]:
				wall.call(sd * lh, zb, sd * lh, zb2, y, y, Vector3(sd, 0, 0))
			zb = zb2
		for sd: float in [1.0, -1.0]:                           # the landing's seaward face either side of the ramp
			wall.call(sd * float(SL.get("solid_half", 1.75)), 0.6, sd * lh, 0.6, y, y, Vector3(0, 0, 1))
		if met:
			wall.call(-lh, -back, lh, -back, y, y, Vector3(0, 0, -1))
		else:                                                   # the ground was not met: steps down off the back
			var rise := float(SL.get("step_rise", 0.2))
			var tread := float(SL.get("step_tread", 0.35))
			var sy := y
			var sz := -back
			for i in 40:
				var g: float = ground.call(0.0, sz - tread)
				if sy - rise <= g:
					break
				sy -= rise
				mb.quad("stone", Vector3(-lh, sy, sz - tread), Vector3(lh, sy, sz - tread), Vector3(lh, sy, sz), Vector3(-lh, sy, sz), Vector3.UP, band)
				mb.quad("stone", Vector3(-lh, sy, sz), Vector3(lh, sy, sz), Vector3(lh, sy + rise, sz), Vector3(-lh, sy + rise, sz), Vector3(0, 0, -1), band.darkened(0.12))
				for sd: float in [1.0, -1.0]:
					wall.call(sd * lh, sz - tread, sd * lh, sz, sy, sy, Vector3(sd, 0, 0))
				sz -= tread
			wall.call(-lh, sz, lh, sz, sy, sy, Vector3(0, 0, -1))
		root.set_meta("landing_back", back)
		root.set_meta("landing_met", met)
	var mi := MeshInstance3D.new()
	mi.name = "RampStone"
	var rm := mats.duplicate()
	rm["cobble"] = town_cobble({"at": Vector2(root.position.x, root.position.z)})
	mi.mesh = mb.commit(rm)
	root.add_child(mi)


## R9: put a boat that lives on a ramp where it is at slide `u` (0 = at rest on the stone, 1 = afloat off the foot).
func _pose_ramp_boat(boat: Node3D, u: float) -> void:
	var R: Dictionary = boat.get_meta("ramp")
	var pose := BoatRoutes.ramp_pose(u, R)
	var at: Vector2 = (R.at as Vector2) + (R.dir as Vector2) * float(pose.d)
	var t := Transform3D(Basis(Vector3.UP, float(R.yaw)) * Basis(Vector3.RIGHT, float(pose.pitch)), Vector3(at.x, float(pose.y), at.y))
	if dry_boat.is_valid():
		dry_boat.call(boat, float(pose.dry))
	if move_boat.is_valid():
		move_boat.call(boat, t)
	else:
		boat.transform = t
	boat.set_meta("ramp_u", u)


## Does fuel come from woodcutters on this ground (A1)? Only where there are woods.
static func wood_rules() -> bool:
	return land == "island" and not Island.resources("woods").is_empty()


## The nearest spot of sea to a place, or null: the first ring (2 m apart) on which the ground
## is under water.
func shore_point(from: Vector2):
	Trades.ready()
	var r := 2.0
	while r <= float(Trades.cfg.boats.search):
		var n := int(maxf(12.0, r * 1.2))
		var best = null
		var low := 0.0
		for k in n:
			var a := TAU * k / n
			var q := from + Vector2(cos(a), sin(a)) * r
			var y := height(q.x, q.y)
			if y < low:
				low = y
				best = q
		if best != null:
			return best
		r += 2.0
	return null


## The fishing families' boats (v1.59): one per fishing family, afloat off the nearest shore to
## their house. Redrawn only when the boats change.
func _draw_boats() -> void:
	_draw_trade_props()
	if HarbourMaster.on() and land == "island":                # M1: the harbour master says where each lies
		_draw_boats_moored()
		return
	var boats: Dictionary = trade.get("boats", {}) if Play.on else {}
	var boat_kinds_shown: Dictionary = trade.get("boat_kinds", {}) if Play.on else {}   # F2
	var sig := str(boats) + str(boat_kinds_shown) + str(show_houses or view == "boxes") + str(services.size())
	if sig == _boats_sig:
		return
	_boats_sig = sig
	for c in boats_node.get_children():
		c.queue_free()
	if boats.is_empty():
		return
	var B: Dictionary = Trades.cfg.boats
	var taken := []
	var ramp_used := {}                                        # R9: one ramp holds one boat
	var HS: Dictionary = harbour_cfg().slipway
	if ramps_on and bool(HS.get("ramp_boats", true)):           # boats moored off the shore keep clear of every ramp's foot and the water off it
		for s in services:
			if str(s.kind) == "slipway" and not s.has("site"):
				var rd: Vector2 = (s.get("dir", Vector2(1, 0)) as Vector2).normalized()
				var along := 2.0
				while along <= float((HS.launch as Array)[-1]) + 4.0:
					taken.append((s.at as Vector2) + rd * along)
					along += 3.0
	for h in plots.houses:
		if h.kind == "annex" or not boats.has(house_id(h)):
			continue
		var on_ramp := false
		var night := night_house(h)   # F4: an anchovy family's lampara gozzo
		if ramps_on and bool(HS.get("ramp_boats", true)) and not night:   # R9: the nearest free ramp within landing reach is this boat's home
			var best := -1
			var bd := float(harbour_cfg().landing_within)
			for si in services.size():
				var s: Dictionary = services[si]
				if str(s.kind) == "slipway" and not s.has("site") and not ramp_used.has(si) and (s.at as Vector2).distance_to(h.m) <= bd:
					bd = (s.at as Vector2).distance_to(h.m)
					best = si
			if best >= 0:
				ramp_used[best] = true
				on_ramp = _ramp_boat(h, services[best], B, HS)
		var sp = shore_point(h.m)
		if sp == null:
			continue
		var out: Vector2 = ((sp as Vector2) - (h.m as Vector2)).normalized()
		var side := Vector2(-out.y, out.x)
		var rng := RandomNumberGenerator.new()
		rng.seed = int(h.seed) * 131 + 3
		var kinds: Dictionary = boat_kinds_shown.get(house_id(h), {})   # F2: the house's gozzos first, then its leudos
		for k in int(boats[house_id(h)]):
			var is_leudo: bool = not kinds.is_empty() and k >= int(kinds.get("gozzo", 0))
			if k == 0 and on_ramp and not is_leudo:
				continue                                            # this one lives on the ramp
			var L: Dictionary = B.get("tartana", {}) if is_leudo else {}
			var b_k := BoatSizes.scale(str(L.get("model", "tartana"))) if is_leudo else 1.0   # B1: a smaller tartana lies closer in, in less room and less water
			var b_out := maxf(float(L.get("out", B.out)) * b_k, float(B.out))
			var b_apart := maxf(float(L.get("apart", B.apart)) * b_k, float(B.apart))
			var b_depth := maxf(float(L.get("depth", B.depth)) * b_k, float(B.depth))
			var at: Vector2 = (sp as Vector2) + out * b_out
			var tries := 0
			var shift := 0.0
			while tries < 24:                                   # deep enough, and clear of the boats already there
				var q: Vector2 = (sp as Vector2) + out * (b_out + 2.0 * (tries / 8)) + side * shift
				var ok := height(q.x, q.y) < -b_depth and not in_sea_block(q)   # L3: never moored under a pier or breakwall
				for t in taken:
					ok = ok and (t as Vector2).distance_to(q) >= b_apart
				if ok:
					at = q
					break
				tries += 1
				shift = b_apart * ((tries + 1) / 2) * (1.0 if tries % 2 == 1 else -1.0)
			taken.append(at)
			var hull: Array = B.hulls[rng.randi() % (B.hulls as Array).size()]
			var boat := PropKit.add(boats_node, str(L.get("model", "tartana")) if is_leudo else "gozzo", Vector3(at.x, 0.0, at.y), rad_to_deg(atan2(side.x, side.y)) + rng.randf_range(-25.0, 25.0), "Afloat",
				{"HullPaint": Color(hull[0], hull[1], hull[2]), "HullTrim": Color(B.trim[0], B.trim[1], B.trim[2])})
			if boat:                                            # its day (C1): mooring, fishing spot, and the way between
				var S: Dictionary = B.sail
				var deep := func(p: Vector2) -> bool: return height(p.x, p.y) < -float(S.clear_depth) and not _by_dock(p, float(S.dock_clear)) and not in_sea_block(p)
				var plan := BoatRoutes.plan(at, out, deep, S, boats_node.get_child_count() - 1, sea_route)
				boat.set_meta("t0", boat.transform)
				boat.set_meta("house", house_id(h))                 # v1.280: whose boat it is (its catch is shown aboard)
				boat.set_meta("home", at)
				boat.set_meta("spot", plan.spot)
				boat.set_meta("way", plan.get("way", PackedVector2Array()))   # L4: round a breakwall or pier
				boat.set_meta("sails", plan.ok)
				GozzoNew.board(boat, hash("fish:%s:%d" % [house_id(h), k]))   # H1: who sails in it
				if night:
					_rig_lampara(boat)
			if boat and float_boat.is_valid():
				float_boat.call(boat)


## M1 (stone and quay run): the harbour master and what he drew from (scripts/mooring.gd).
var _moorings: Mooring
## Q1: the Quay tool and the quays that stand (scripts/quay_tool.gd).
var _quays: QuayTool = null
func quays() -> QuayTool:
	if _quays == null:
		_quays = QuayTool.new(self)
	return _quays


## G5: the ways on to the breakwalls that stand (scripts/breakwall_way.gd).
var _breakwalls: BreakwallWay = null
func breakwalls() -> BreakwallWay:
	if _breakwalls == null:
		_breakwalls = BreakwallWay.new(self)
	return _breakwalls


## Which side of a wall along these corners its harbour is on (BreakwallStone.harbour_side).
func wall_side(pts: PackedVector2Array) -> float:
	return BreakwallStone.harbour_side(pts, func(q: Vector2) -> float:
		if not quays().at(q).is_empty():                         # G5: boats lie at a quay, so that is the harbour (its paving is no shore)
			return 0.0
		return Calm.open_share(q, func(p: Vector2) -> bool: return calm_blocked(p)) + (0.0 if height(q.x, q.y) < 0.0 else 1.0))


## Q1: a quay was built or taken away: the ground is flat there, or as it was.
func quays_changed() -> void:
	sync_pads()
	_pier_sig = "-"
	_sync_pier_blocks()


func moorings() -> Mooring:
	if _moorings == null:
		_moorings = Mooring.new(self)
	return _moorings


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


## F4: does this house fish by night, with a lampara?
func night_house(h: Dictionary) -> bool:
	return bool((Trades.cfg.trades.get(str(h.get("use", "home")), {}) as Dictionary).get("night", false)) and night_boats_on


## M1: the fishing families' boats, each at the place the harbour master gave it, and its day at sea from there.
func _draw_boats_moored() -> void:
	var boats: Dictionary = trade.get("boats", {}) if Play.on else {}
	var kinds_shown: Dictionary = trade.get("boat_kinds", {}) if Play.on else {}
	var hm := moorings()
	hm.refresh()
	var sig := "%s%s%s%d" % [str(boats), str(kinds_shown), str(show_houses or view == "boxes"), hm.version]
	if sig == _boats_sig:
		return
	_boats_sig = sig
	for c in boats_node.get_children():
		c.queue_free()
	hm.draw_buoys(boats_node.get_parent())
	if boats.is_empty():
		return
	var B: Dictionary = Trades.cfg.boats
	var HS: Dictionary = harbour_cfg().slipway
	var pick := 0
	for h in plots.houses:
		var hid := house_id(h)
		if h.kind == "annex" or not boats.has(hid):
			continue
		var night := night_house(h)
		var rng := RandomNumberGenerator.new()
		rng.seed = int(h.seed) * 131 + 3
		var kinds: Dictionary = kinds_shown.get(hid, {})
		for k in int(boats[hid]):
			var big: bool = not kinds.is_empty() and k >= int(kinds.get("gozzo", 0))
			var key := "fish:%s:%d" % [hid, k]
			var sp := hm.spot(key)
			var hull: Array = B.hulls[rng.randi() % (B.hulls as Array).size()]
			if sp.is_empty():
				continue
			pick += 1
			if sp.how == "ramp":
				for s in services:
					if str(s.kind) == "slipway" and str(s.at) == str(sp.id.ramp):
						_ramp_boat(h, s, B, HS)
						break
				continue
			_fishing_boat(key, sp, hid, big, night, hull, pick)
	fishing_day().carry_on()                                   # H1: those at sea stay where they are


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


## M1: a gozzo drawn up on the beach lies and slides as one on a boat ramp does, on the beach's own slope.
func _beach_boat(boat: Node3D, sp: Dictionary) -> void:
	var b: Dictionary = sp.beach
	boat.set_meta("ramp", {"at": sp.at, "dir": b.dir, "yaw": float(sp.yaw), "rest": 0.0, "launch": float(b.launch) + 1.0, "deck": float(b.y), "slope_deg": rad_to_deg(atan(float(b.slope))),
		"keel": float(HarbourMaster.cfg.beach.keel), "level_over": 0.6})
	_pose_ramp_boat(boat, 0.0)


var night_boats_on: bool:                   # F4: flag --nonightboats: anchovy boats go out by day like the fishing boats, with no lamp
	get:
		return not Engine.has_meta("nonightboats")


## F4 (v1.214): an anchovy gozzo's lamp: the lampara on its bow, a warm glow in its glass and a real light
## over the water, lit from dusk to dawn (trades.json night_boats).
func _rig_lampara(boat: Node3D) -> void:
	var N: Dictionary = Trades.cfg.night_boats
	boat.set_meta("night", true)
	var foot: Array = Rowing.cfg.look.lamp_at if boat.has_meta("gozzo_new") else N.lamp_at   # H1: on the new boat it stands on the foredeck
	var at := Vector3(foot[0], foot[1], foot[2])
	PropKit.add(boat, "lampara", at, float(N.lamp_yaw))
	var glass := at + Vector3(N.glass_at[0], N.glass_at[1], N.glass_at[2])
	var glow := MeshInstance3D.new()
	glow.name = "LamparaGlow"
	var sm := SphereMesh.new()
	sm.radius = float(N.glow_radius)
	sm.height = float(N.glow_radius) * 2.0
	sm.radial_segments = 10
	sm.rings = 5
	glow.mesh = sm
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.albedo_color = Color(N.colour[0], N.colour[1], N.colour[2])
	gm.emission_enabled = true
	gm.emission = Color(N.colour[0], N.colour[1], N.colour[2])
	gm.emission_energy_multiplier = float(N.glow_energy)
	glow.material_override = gm
	glow.position = glass
	glow.visible = false
	boat.add_child(glow)
	var halo := Sprite3D.new()                                 # a soft warm halo round the glass, always facing the camera
	halo.name = "LamparaHalo"
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 64
	gt.height = 64
	var gr := Gradient.new()
	gr.set_color(0, Color(N.colour[0], N.colour[1], N.colour[2], float(N.halo_alpha)))
	gr.set_color(1, Color(N.colour[0], N.colour[1] * 0.8, N.colour[2] * 0.6, 0.0))
	gr.add_point(0.18, Color(N.colour[0], N.colour[1], N.colour[2], float(N.halo_alpha) * 0.45))   # a bright core, then a long soft fall
	gr.add_point(0.5, Color(N.colour[0], N.colour[1] * 0.9, N.colour[2] * 0.7, float(N.halo_alpha) * 0.12))
	gt.gradient = gr
	halo.texture = gt
	halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	halo.shaded = false
	halo.transparent = true
	halo.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	halo.pixel_size = float(N.halo_m) / 64.0
	halo.modulate = Color(1.3, 1.2, 1.05)
	halo.position = glass
	halo.visible = false
	boat.add_child(halo)
	var l := OmniLight3D.new()
	l.name = "LamparaLight"
	l.light_color = Color(N.colour[0], N.colour[1], N.colour[2])
	l.omni_range = float(N.light_range)
	l.omni_attenuation = 1.3
	l.light_energy = float(N.light_energy)
	l.light_specular = 0.6
	l.position = glass
	l.visible = false
	boat.add_child(l)




## R9: a fishing family's boat that lives on a boat ramp. False if the boat could not be made.
func _ramp_boat(h: Dictionary, s: Dictionary, B: Dictionary, HS: Dictionary) -> bool:
	var dir: Vector2 = (s.get("dir", Vector2(1, 0)) as Vector2).normalized()
	var yaw := atan2(dir.x, dir.y)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(h.seed) * 131 + 3
	var hull: Array = B.hulls[rng.randi() % (B.hulls as Array).size()]
	var S: Dictionary = B.sail
	var deep := func(p: Vector2) -> bool: return height(p.x, p.y) < -float(S.clear_depth) and not _by_dock(p, float(S.dock_clear)) and not in_sea_block(p)
	var launch := float((HS.launch as Array)[0])
	var plan := {"ok": false, "spot": Vector2.ZERO}
	for l in HS.launch:                                        # afloat at the first distance off the ramp where a course can be sailed
		var p: Vector2 = (s.at as Vector2) + dir * float(l)
		if height(p.x, p.y) < -float(B.depth):
			var pl := BoatRoutes.plan(p, dir, deep, S, boats_node.get_child_count(), sea_route)
			if pl.ok:
				launch = float(l)
				plan = pl
				break
	var home: Vector2 = (s.at as Vector2) + dir * launch
	var boat := PropKit.add(boats_node, "gozzo", Vector3(home.x, 0.0, home.y), rad_to_deg(yaw), "Afloat",
		{"HullPaint": Color(hull[0], hull[1], hull[2]), "HullTrim": Color(B.trim[0], B.trim[1], B.trim[2])})
	if boat == null:
		return false
	boat.set_meta("t0", boat.transform)
	boat.set_meta("house", house_id(h))
	boat.set_meta("home", home)
	boat.set_meta("spot", plan.spot)
	boat.set_meta("way", plan.get("way", PackedVector2Array()))
	boat.set_meta("sails", plan.ok)
	GozzoNew.board(boat, hash("fish:%s:0" % house_id(h)))      # H1: who sails in it
	boat.set_meta("ramp", {"at": s.at, "dir": dir, "yaw": yaw, "rest": float(HS.rest), "launch": launch, "deck": float(harbour_cfg().deck_above_water),
		"slope_deg": float(PropKit.pieces.get("slipway", {}).get("slope_deg", 16.7)), "keel": float(HS.keel), "level_over": float(HS.get("level_over", 1.0))})
	if float_boat.is_valid():
		float_boat.call(boat)
	_pose_ramp_boat(boat, 0.0)
	return true


## Overnight 3: the boats a town owns but is not using, moored alongside its dock (or off its
## boatyard's shore if it has no dock), and the boat loaded for founding with its cargo on deck.
## Numbers: data/boatyard.json moored. Drawn again only when what is moored changes.
var moored_node: Node3D
var _moored_sig := ""
var _moored_t := 0.0

func moored_boats() -> Array:
	var out := []                                             # [{"town", "kind", "loaded"}]
	if not Play.on or not Boatyard.on:
		return out
	for tid in Towns.ids():
		var b := boat_book(tid)
		var used := boats_used(tid)
		if not boat_load.is_empty() and int(boat_load.from) == tid:
			out.append({"town": tid, "kind": str(boat_load.boat), "loaded": true})
			used[str(boat_load.boat)] = int(used.get(str(boat_load.boat), 0)) - 1
		for k in Boatyard.fleet(b):
			for n in maxi(0, int(b.boats[k]) - int(used.get(k, 0))):
				out.append({"town": tid, "kind": str(k), "loaded": false})
	return out


func _draw_moored(delta: float) -> void:
	_moored_t += delta
	if _moored_t < 0.5:
		return
	_moored_t = 0.0
	var list := moored_boats()
	var docks := []
	for s in services:
		if str(s.kind) in ["dock", "boatyard"] and not s.has("site"):
			docks.append([s.kind, s.at, s.get("dir", Vector2.ZERO), int(s.get("town", 0))])
	var sig := str(list) + str(docks) + str(boat_load.get("cargo", {}))
	var by_master := HarbourMaster.on() and land == "island"
	if by_master:                                              # M1
		sig += str(Routes.list.size()) + str(moorings().version)
	if sig == _moored_sig:
		return
	_moored_sig = sig
	if by_master:
		if moorings().refresh():
			_draw_boats()
			_moored_sig = str(list) + str(docks) + str(boat_load.get("cargo", {})) + str(Routes.list.size()) + str(moorings().version)
	if moored_node == null:
		moored_node = Node3D.new()
		moored_node.name = "MooredBoats"
		add_child(moored_node)
	for c in moored_node.get_children():
		c.queue_free()
	var M: Dictionary = Boatyard.cfg.get("moored", {})
	Voyages.ready()                                           # (the boats' models; not loaded yet before any voyage)
	if by_master:
		var nth := {}
		for i in list.size():
			var e: Dictionary = list[i]
			var kk := "%d:%s" % [int(e.town), str(e.kind)]
			var key := "load:%d" % int(e.town) if bool(e.loaded) else "idle:%s:%d" % [kk, int(nth.get(kk, 0))]
			if not bool(e.loaded):
				nth[kk] = int(nth.get(kk, 0)) + 1
			var sp := moorings().spot(key)
			if sp.is_empty():
				continue
			var model := str(Voyages.cfg.boats.get(e.kind, {}).get("model", e.kind))
			var boat := PropKit.add(moored_node, model, Vector3(sp.at.x, 0.0, sp.at.y), rad_to_deg(float(sp.yaw)), str(M.get("variant", "Afloat")))
			if boat == null:
				continue
			boat.name = "Moored_%s_%d" % [e.kind, i]
			boat.set_meta("moored", e)
			boat.set_meta("place", key)
			if bool(e.loaded):
				_show_cargo(boat, model, boat_load.get("cargo", {}))
			if float_boat.is_valid():
				float_boat.call(boat)
			if sp.how == "beach":
				_beach_boat(boat, sp)
			else:
				moorings().tie(boat, sp)
		return
	var by_town := {}
	for e in list:
		if not by_town.has(e.town):
			by_town[e.town] = []
		by_town[e.town].append(e)
	for tid in by_town:
		var boats: Array = by_town[tid]
		boats.sort_custom(func(a, b): return bool(a.loaded) or (not bool(b.loaded) and float(M.get("length", {}).get(a.kind, 7.0)) * BoatSizes.scale(str(a.kind)) > float(M.get("length", {}).get(b.kind, 7.0)) * BoatSizes.scale(str(b.kind))))
		var dock = _dock_of(tid)
		var a: Vector2
		var dir: Vector2
		var room := 0.0
		if dock != null:
			a = dock.at
			dir = (dock.get("dir", Vector2(1, 0)) as Vector2).normalized()
			room = dock_reach(dock)
		else:
			var yards := town_boatyards(tid)
			if yards.is_empty():
				continue
			var sp = shore_point(yards[0].at)
			if sp == null:
				continue
			a = sp
			dir = ((sp as Vector2) - (yards[0].at as Vector2)).normalized()
		var side := Vector2(-dir.y, dir.x)
		var used_along := [0.0, 0.0]
		var beyond := 0.0
		for i in boats.size():
			var e: Dictionary = boats[i]
			var ln := float(M.get("length", {}).get(e.kind, 7.0)) * BoatSizes.scale(str(e.kind))   # B1: the model's length and beam, at the size it is drawn
			var bm := float(M.get("beam", {}).get(e.kind, 2.2)) * BoatSizes.scale(str(e.kind))
			var sd := i % 2
			var at: Vector2
			var yaw := rad_to_deg(atan2(dir.x, dir.y))
			if used_along[sd] + ln + float(M.get("gap", 2.0)) <= room - float(M.get("shore_keep", 4.0)):
				var along: float = room - float(M.get("end_keep", 1.5)) - used_along[sd] - ln * 0.5   # from the dock's end towards the shore
				at = a + dir * along + side * (1.0 if sd == 0 else -1.0) * (bm * 0.5 + float(M.get("off", 1.6)))
				used_along[sd] = float(used_along[sd]) + ln + float(M.get("gap", 2.0))
			else:                                                 # no room alongside: at anchor beyond the dock's end
				at = a + dir * (room + 6.0 + beyond + ln * 0.5) + side * (bm * 1.5 * (1.0 if i % 2 == 0 else -1.0))
				beyond += ln + float(M.get("gap", 2.0))
			var model := str(Voyages.cfg.boats.get(e.kind, {}).get("model", e.kind))
			var boat := PropKit.add(moored_node, model, Vector3(at.x, 0.0, at.y), yaw, str(M.get("variant", "Afloat")))
			if boat == null:
				continue
			boat.name = "Moored_%s_%d" % [e.kind, i]
			boat.set_meta("moored", e)
			if bool(e.loaded):
				_show_cargo(boat, model, boat_load.get("cargo", {}))
			if float_boat.is_valid():
				float_boat.call(boat)


## Overnight 5: the Map layers that this node draws: springs, reach view, boat courses.
func _apply_layers() -> void:
	if MapLayers.version == _layers_v:
		return
	MapLayers.ready()
	_layers_v = MapLayers.version
	springs_mi.visible = MapLayers.shown("springs")
	var rv := "all" if MapLayers.shown("reach") else "off"
	if rv != reach_view and (rv == "off" or reach_view == "off"):
		reach_view = rv
		if reach_btn:
			reach_btn.text = " Reach: %s " % reach_view
		_draw_reach()
	if show_courses != MapLayers.shown("courses"):
		show_courses = MapLayers.shown("courses")
		if courses_btn:
			courses_btn.text = " Show boat courses: %s " % ("on" if show_courses else "off")


## Overnight 4: the moored boat under a screen spot (within moored.click_px of its middle), or null:
## {"town", "kind", "loaded"}.
func moored_under(pos: Vector2):
	if moored_node == null or cam == null:
		return null
	var best = null
	var bd := float(Boatyard.cfg.get("moored", {}).get("click_px", 60.0))
	for c in moored_node.get_children():
		if c.is_queued_for_deletion() or not c.has_meta("moored"):
			continue
		var p3: Vector3 = (c as Node3D).global_position + Vector3(0, 1.5, 0)
		if (cam as Camera3D).is_position_behind(p3):
			continue
		var d := (cam as Camera3D).unproject_position(p3).distance_to(pos)
		if d < bd:
			bd = d
			best = c.get_meta("moored")
	return best


## Overnight 4: while a boat is loaded to found a town, "found a town here" over every free spring
## of a charted island other than the loading town's own.
var _found_hints: Node3D = null
var _found_sig := ""
func _draw_found_hints() -> void:
	var sig := str(boat_load.get("from", -1)) + str(boat_load.is_empty()) + str(services.size()) + str(Chart.version)
	if sig == _found_sig:
		return
	_found_sig = sig
	if _found_hints != null:
		_found_hints.queue_free()
		_found_hints = null
	if boat_load.is_empty() or land != "island":
		return
	_found_hints = Node3D.new()
	_found_hints.name = "FoundHints"
	add_child(_found_hints)
	var home := Island.which(Towns.book(int(boat_load.from)).at.x, Towns.book(int(boat_load.from)).at.y)
	for sp in springs():
		var ii := Island.which(sp.x, sp.y)
		if ii == home or not charted_at(sp) or services.any(func(o): return (o.at as Vector2).distance_to(sp) < 1.0):
			continue
		var l := Label3D.new()
		l.text = str(Founding.cfg().get("how", {}).get("hint", "found a town here"))
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.font_size = 30
		l.outline_size = 10
		l.fixed_size = true                                    # the same size on screen however far
		l.pixel_size = 0.0011
		l.modulate = Color(1.0, 0.85, 0.35)
		l.position = Vector3(sp.x, height(sp.x, sp.y) + 14.0, sp.y)
		l.name = "FoundHint"
		_found_hints.add_child(l)


## True if p is within `keep` metres of a placed dock (boats sail round it, C1).
## L4 (v1.221): is this spot of sea on a breakwall or a drawn pier, or too close to one for a boat?
var _blocks_for := ""
var _blocks := []
func in_sea_block(p: Vector2) -> bool:
	var sig := ""
	for s in services:
		if str(s.kind) in ["breakwall", "pier", "quay"] and not s.has("site"):
			sig += "%s%d%s;" % [str(s.at), hash(s.get("pts", 0)), str(s.get("n", ""))]
	if sig != _blocks_for:
		_blocks_for = sig
		_blocks = _pier_block_polys()
	for poly in _blocks:
		if Geometry2D.is_point_in_polygon(p, PackedVector2Array(poly)):
			return true
	return false


## L4: a way by sea from a to b round land, piers and breakwalls (SeaLanes), or empty.
func sea_route(a: Vector2, b: Vector2) -> PackedVector2Array:
	_sync_pier_blocks()
	if not SeaLanes.is_set() or not SeaLanes.reaches(a, b):
		return PackedVector2Array()
	return sea_path(a, b)


func _by_dock(p: Vector2, keep: float) -> bool:
	for s in services:
		if str(s.kind) == "dock":
			var a: Vector2 = s.at
			var b: Vector2 = a + (s.get("dir", Vector2(1, 0)) as Vector2) * (dock_length() + 6.0)
			if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < keep:
				return true
	return false


static var _flags := {}
## True if the game was started with this flag (after "--").
static func flag(name: String) -> bool:
	if not _flags.has(name):
		_flags[name] = OS.get_cmdline_user_args().has(name)
	return _flags[name]


## J4: the towns that have a dock, {town id: true}.
## X1: {town id: the level of its highest dockhouse (0 = a bare dock)} for every town with a dock.
func docks_by_town() -> Dictionary:
	var out := {}
	for s in services:
		if is_landing(s):
			out[int(s.get("town", 0))] = dockhouse_level(int(s.get("town", 0)))
	_berths_tell(out)
	return out


## H2: is this a place boats call: a dock, or a pier built out from the shore? (A pier that only branches
## from another is part of that one's harbour.)
static func is_landing(s: Dictionary) -> bool:
	return not s.has("site") and (str(s.kind) == "dock" or (str(s.kind) == "pier" and str(s.get("from", "shore")) == "shore") or (str(s.kind) == "quay" and s.has("poly") and StoneRun.on("quay")))


## H3: is the dockhouse the harbour's fixed point (harbour.json dockhouse.on_pier; Test tools)?
static func dockhouse_fixed() -> bool:
	return bool(harbour_cfg().dockhouse.get("on_pier", true))


## H3: a dockhouse's [width, depth] in metres at a level (from the kit).
static func dockhouse_size(level: int) -> Array:
	var S: Array = harbour_cfg().dockhouse.size
	return S[clampi(level, 1, S.size()) - 1]


## H3: a dockhouse's footprint: it runs out `depth` from where it joins (its `at`), along its `dir`.
## The first `trim` metres are left off, so it does not count as touching the deck it stands against.
static func dockhouse_rect(s: Dictionary, extra := 0.0, trim := 0.0) -> Array:
	var sz := dockhouse_size(int(s.get("level", 1)))
	var d: Vector2 = (s.get("dir", Vector2(1, 0)) as Vector2).normalized()
	var p := Vector2(-d.y, d.x)
	var hw := float(sz[0]) * 0.5 + extra
	var a: Vector2 = (s.at as Vector2) + d * (trim - (extra if trim <= 0.0 else 0.0))
	var b: Vector2 = (s.at as Vector2) + d * (float(sz[1]) + extra)
	return [a - p * hw, a + p * hw, b + p * hw, b - p * hw]


## H3: a town's dockhouse (the one of the highest level), or null.
func _dockhouse_of(tid: int):
	var best = null
	for s in services:
		if str(s.kind) == "dockhouse" and not s.has("site") and int(s.get("town", 0)) == tid and (best == null or int(s.get("level", 1)) > int(best.get("level", 1))):
			best = s
	return best


## H3: where a town's boats stand off, `extra` metres clear: beyond its dockhouse (the harbour's fixed point)
## when it has one, else beyond the far end of this dock or pier.
func sea_end_of(dock: Dictionary, extra: float) -> Vector2:
	var dh = _dockhouse_of(int(dock.get("town", 0))) if dockhouse_fixed() else null
	if dh != null and dh.has("dir"):
		return (dh.at as Vector2) + (dh.dir as Vector2).normalized() * (float(dockhouse_size(int(dh.get("level", 1)))[1]) + extra)
	return (dock.at as Vector2) + (dock.get("dir", Vector2(1, 0)) as Vector2).normalized() * (dock_reach(dock) + extra)


## H3: where a dockhouse clicked at `click` would stand: the nearest joint of a dock or pier within reach:
## {"ok", "why", "at", "dir", "town"}. Not ok with the reason when no deck is near or the nearest joint has
## no room.
func dockhouse_spot(click: Vector2) -> Dictionary:
	Piers.ready()
	var Z: Dictionary = harbour_cfg().dockhouse
	var best := {"ok": false, "why": str(Z.words.where)}
	var bd := INF
	var dock_walk := dock_length() - Piers.head()
	for s in services:
		if not (str(s.kind) in ["dock", "pier"]) or s.has("site"):
			continue
		var L := Piers.line_of(s, dock_walk)
		if Piers.dist(L, click) > float(Z.snap):
			continue
		var cands := Piers.joints(L)
		if str(s.kind) == "dock" and click.distance_to(L.at) < 3.0:   # as before: a click where the dock meets the shore puts it on the dock's end
			cands = [cands[0]]
		for c in cands:
			var dd: float = (c[0] as Vector2).distance_to(click)
			if dd < bd:
				bd = dd
				var why := _dockhouse_why({"kind": "dockhouse", "at": c[0], "dir": c[1], "level": 1})
				best = {"ok": why == "", "why": why, "at": c[0], "dir": c[1], "town": int(s.get("town", 0))}
	for s in quays().standing():                              # Q3: against a quay's edge, out over the water, as against a pier's side
		if not StoneRun.on("quay") or Quay.away(s.poly, click) > float(Z.snap) + 4.0 or bd < 4.0:
			continue
		var tries := []
		for h in quays().hosts(s):
			var n := maxi(1, int(float(h.line.len) / float(Quay.cfg.berths.house_every)))
			for k in n:
				var by := Quay.beside(h.line, float(h.line.len) * (k + 0.5) / n, float(dockhouse_size(1)[0]))   # (D3: along a curve, where its front touches)
				tries.append([(by[0] as Vector2).distance_to(click), by[0], by[2]])
		tries.sort_custom(func(a, b): return a[0] < b[0])
		for k in mini(3, tries.size()):                        # the nearest place, or the next if there is no room
			var why := _dockhouse_why({"kind": "dockhouse", "at": tries[k][1], "dir": tries[k][2], "level": 1})
			if k == 0 or why == "":
				bd = tries[0][0]
				best = {"ok": why == "", "why": why, "at": tries[k][1], "dir": tries[k][2], "town": int(s.get("town", 0)), "on": "quay"}
			if why == "":
				break
	return best


func _dockhouse_why(h: Dictionary) -> String:
	var Z: Dictionary = harbour_cfg().dockhouse
	var rect := dockhouse_rect(h, 0.0, 0.3)
	var mid: Vector2 = (rect[0] + rect[1] + rect[2] + rect[3]) * 0.25
	for q in [rect[0], rect[1], rect[2], rect[3], mid]:
		if height(q.x, q.y) > 0.0:
			return str(Z.words.land)
	var dock_walk := dock_length() - Piers.head()
	for o in services:
		if o.has("site") or Towns.is_well(str(o.kind)) or Towns.is_piazzetta(str(o.kind)):
			continue
		var theirs := service_shapes(o, 0.2) if str(o.kind) != "quay" else service_shapes(o)
		if str(o.kind) in ["dock", "pier"]:
			theirs = Piers.shapes(Piers.line_of(o, dock_walk))
		for b in theirs:
			if Plots._overlap(rect, b):
				return str(Z.words.into) % str(Households.cfg.services.get(str(o.kind), {}).get("name", o.kind))
	return ""


## H2: shore to the far end of a dock or pier, in metres.
static func dock_reach(s: Dictionary) -> float:
	if str(s.kind) == "quay":
		return float(Piers.line_of(s, 0.0).len)
	return Piers.length(int(s.get("n", 1))) if str(s.kind) == "pier" else dock_length()


## H2: the depth of each berth of a town's docks and piers, shallowest first.
func berth_depths(tid: int) -> Array:
	var mine := []
	var lines := []
	for s in services:
		if str(s.kind) in ["dock", "pier"] and not s.has("site"):
			var L := Piers.line_of(s, dock_length() - Piers.head())
			lines.append(L)
			if int(s.get("town", 0)) == tid:
				mine.append(L)
	var B: Dictionary = harbour_cfg().berths
	var more := []                                            # Q3: along a quay's edge
	for s in quays().standing():
		if int(s.get("town", 0)) == tid and StoneRun.on("quay"):
			for h in quays().hosts(s):
				for k in int(floor(float(h.line.len) / float(B.every) + 0.001)):
					var by := Quay.spot(h.line, (k + 0.5) * float(B.every))
					more.append((by[0] as Vector2) + (by[2] as Vector2) * float(B.off))
	for s in services:                                        # H3: a dockhouse takes the berths under it
		if str(s.kind) == "dockhouse" and s.has("dir") and not s.has("site"):
			var sz := dockhouse_size(int(s.get("level", 1)))
			lines.append({"at": s.at as Vector2, "dir": (s.dir as Vector2).normalized(), "walk": float(sz[1]), "len": float(sz[1]), "walk_w": float(sz[0]), "head_w": float(sz[0])})
	var out := Piers.berth_depths(mine, lines, B, func(q: Vector2) -> float: return -height(q.x, q.y))
	for q: Vector2 in more:
		if -height(q.x, q.y) >= float(B.least_depth) and not lines.any(func(L): return Piers.dist(L, q) < float(B.off)):
			out.append(-height(q.x, q.y))
	if not more.is_empty():
		out.sort()
	return out


## H2: tell the route rules each harbour's berths, and how many an outpost's boat holds.
func _berths_tell(docks: Dictionary) -> void:
	Routes.ready()
	var all := {}
	var taken := {}
	if berths_on and land == "island":
		for tid in docks:
			all[tid] = berth_depths(int(tid))
		for s in services:
			if s.has("outpost") and not s.has("site"):
				taken[int(s.outpost.home)] = int(taken.get(int(s.outpost.home), 0)) + 1
	if has_meta("berth_hold"):                                # a test holds berths of the first town, as more outposts' boats would
		for tid in docks:
			taken[tid] = int(taken.get(tid, 0)) + int(get_meta("berth_hold"))
			break
	Routes.berths = all
	Routes.berths_taken = taken


var berths_on := true                          # H2: Test tools / --noberths


## H2: how a town's berths stand: {"total", "used": boats that call here (routes by sea, outposts),
## "by": {boat kind: berths deep enough for it}, "deepest"}.
func berths_of(tid: int) -> Dictionary:
	var depths := berth_depths(tid)
	var used := 0
	for r in Routes.list:
		if not Routes.is_land(r) and (int(r.from) == tid or int(r.to) == tid):
			used += 1
	for s in services:
		if s.has("outpost") and not s.has("site") and int(s.outpost.home) == tid:
			used += 1
	var by := {}
	for k in Routes.cfg.boats:
		by[k] = 0
		for d in depths:
			by[k] += 1 if float(d) >= Routes.depth_need(str(k)) else 0
	return {"total": depths.size(), "used": used, "by": by, "deepest": float(depths[-1]) if not depths.is_empty() else 0.0}


func berth_words(tid: int) -> String:
	var B := berths_of(tid)
	var parts := []
	for k in Routes.cfg.boats:
		parts.append("%s %d" % [str(Routes.cfg.boats[k].name), int(B.by[k])])
	return "Berths: %d of %d in use. Deep enough for: %s. The deepest berth has %s m of water." % [mini(int(B.used), int(B.total)), int(B.total), ", ".join(parts), Routes._m(float(B.deepest))]


## B1, X1: raise a dockhouse one level, paid from the active town's purse and stone. "" or why not.
func raise_dockhouse(s: Dictionary) -> String:
	var lv := int(s.get("level", 1))
	var LV: Array = harbour_cfg().dockhouse.levels
	if lv >= LV.size():
		return "the dockhouse is at its top level"
	var c := int(LV[lv].coin)
	var st := int(LV[lv].stone)
	if Play.on and (Coin.purse < c or int(Trades.stock.get("stone", 0)) < st):
		return "raising the dockhouse to level %d wants %d coin and %d stone" % [lv + 1, c, st]
	if Play.on:
		Coin.purse -= c
		Trades.stock["stone"] = int(Trades.stock.get("stone", 0)) - st
		if Origins.on:
			Origins.spend(Towns.book(), st)
		Records.note(int(Towns.book().id), "coin", "building", c)
		Records.note(int(Towns.book().id), "stone", "building", st)
	s["level"] = lv + 1
	_save_services()
	services_changed()
	return ""


## The boatyard's free upgrade (Adam, 18 Dec 2026): the level 2 look (Z3). No cost, no way back, looks only.
func raise_boatyard(s: Dictionary) -> String:
	if int(s.get("level", 1)) >= 2:
		return "the boatyard already has its level 2 look"
	s["level"] = 2
	_save_services()
	services_changed()
	return ""


## The lighthouse's free upgrade (Adam, 17 Dec 2026): built 12 m tall, raised once to 19.4 m. No cost, no way back.
func raise_lighthouse(s: Dictionary) -> String:
	if int(s.get("level", 1)) >= 2:
		return "the lighthouse is already at its full height"
	s["level"] = 2
	_save_services()
	services_changed()
	return ""


## X1: a town's highest dockhouse level (0 = none).
func dockhouse_level(tid: int) -> int:
	var lv := 0
	for s in services:
		if str(s.kind) == "dockhouse" and not s.has("site") and int(s.get("town", 0)) == tid:
			lv = maxi(lv, int(s.get("level", 1)))
	return lv


## J4: every town's name by id, for the route lines.
func town_names() -> Dictionary:
	var out := {}
	for tid in Towns.ids():
		out[tid] = str(Towns.book(tid).name) if str(Towns.book(tid).name) != "" else "the town"
	return out


## J4: the end of a rent day for the boat routes: yesterday's deliveries are used up, each
## sending town pays its boats, and the boats carry what waits. Returns a message, or "".
func routes_day() -> String:
	Routes.ready()
	if not bool(Routes.cfg.on) or Routes.list.is_empty():
		return ""
	var books := {}
	var left := {}
	for tid in Towns.ids():
		var b := Towns.book(tid)
		Routes.used(b)
		books[tid] = b
		Records.note(int(b.id), "coin", "boats", mini(int(b.purse), Routes.upkeep(tid)))
		b.purse = int(b.purse) - mini(int(b.purse), Routes.upkeep(tid))
		left[tid] = {}
		var goods: Dictionary = trade_by.get(tid, trade if tid == Towns.active else {}).get("goods", {})
		for g in goods:
			left[tid][g] = int(goods[g].get("left", 0)) + int(goods[g].get("no_stall", 0)) + int(goods[g].get("in_store", 0))   # K1: as the trade post
	var store_left := {}                                       # K3: what each store house has left, for store-to-store routes
	for tid in Towns.ids():
		store_left[tid] = {}
		for st in trade_by.get(tid, trade if tid == Towns.active else {}).get("stores", []):
			store_left[tid][str(st.get("key", ""))] = (st.get("left", {}) as Dictionary).duplicate()
	var tallies := {}                                          # C3: the boats are loaded and unloaded by what each town's carrying has left over
	for tid in Towns.ids():
		tallies[tid] = carry_tally(tid)
		if Calm.on() and tallies[tid] is Dictionary and not (tallies[tid] as Dictionary).is_empty():
			tallies[tid]["calm"] = Calm.speed(town_calm(int(tid)))   # W1
	var ways := {}                                             # carts plan D3: today's way for each land route
	if Haul.roads_on:
		for r in Routes.list:
			if Routes.is_land(r) and books.has(int(r.from)) and books.has(int(r.to)):
				ways[int(r.id)] = land_way_between(int(r.from), int(r.to), str(r.get("from_store", "")), str(r.get("to_store", "")))
	var trips := Routes.day(books, left, store_left, {"carry": tallies, "docks": docks_by_town(), "ways": ways})
	if trips.is_empty():
		return ""
	var names := town_names()
	var parts := PackedStringArray()
	for t in trips:
		parts.append("%d %s from %s to %s" % [int(t.units), str(Routes.cfg.goods[t.good].name), str(names.get(int(t.from), "a town")), str(names.get(int(t.to), "a town"))])
	return "Boats carried " + ", ".join(parts) + "."


## J4: the route boats, for show: each sails from its town's dock to the other town's dock
## in the morning and back in the afternoon (the fishing boats' day, BoatRoutes).
var _route_boats := {}
func _sail_route_boats() -> void:
	Routes.ready()
	var S: Dictionary = Trades.cfg.boats.sail
	var phase := day_phase()
	var live := {}
	var nth := 0
	for r in Routes.list:
		var da = _dock_of(int(r.from))
		var db = _dock_of(int(r.to))
		if da == null or db == null or Routes.is_land(r):
			continue
		var a: Vector2 = (da.at as Vector2) + (da.get("dir", Vector2(1, 0)) as Vector2).normalized() * (dock_reach(da) + 5.0 + 3.0 * (int(r.id) % 3))
		var b: Vector2 = (db.at as Vector2) + (db.get("dir", Vector2(1, 0)) as Vector2).normalized() * (dock_reach(db) + 5.0 + 3.0 * (int(r.id) % 3))
		var leg := "out" if day_phase() < (float(S.out_to) + float(S.back_from)) * 0.5 else "back"
		if HarbourMaster.on() and land == "island":               # M1: one after the other, not on top of each other
			phase = maxf(0.0, day_phase() - boat_ways().late("route:%d" % int(r.id), leg, _route_late(nth)))   # E3: or later, if the way is clear then
			nth += 1
		var st := BoatRoutes.state(phase, S)
		var off := float(Routes.cfg.get("sail", {}).get("stand_off", 0.0))   # out to sea, across, and in: not straight over a headland
		var way: Array[Vector2] = [a, a + (da.get("dir", Vector2(1, 0)) as Vector2).normalized() * off, b + (db.get("dir", Vector2(1, 0)) as Vector2).normalized() * off, b]
		var pa := {}
		var pb := {}
		var course: PackedVector2Array
		if HarbourMaster.on() and land == "island":               # M1: from its own berth to its berth at the other end
			pa = moorings().spot("route:%d" % int(r.id))
			pb = moorings().spot("visit:%d" % int(r.id))
		if not pa.is_empty() and not pb.is_empty():
			course = moorings().course(int(r.id), pa, pb)
			a = course[0]
			b = course[course.size() - 1]
		else:
			course = sea_path(a, b)                                 # K2: the boat's course round the land
		course = boat_ways().way("route:%d" % int(r.id), leg, course)   # E3: to the right of its middle
		var steered := course.size() > 2 or SeaLanes.is_set()
		if steered:
			off = 1.0
			way = [a, course[1], course[-2], b]
		var at := a
		var head: Vector2 = (way[1] - a).normalized() if off > 0.0 else (b - a).normalized()
		var along := -1.0
		if st == "out":
			along = smoothstep(0.0, 1.0, (phase - float(S.out_from)) / maxf(0.001, float(S.out_to) - float(S.out_from)))
		elif st == "fishing":
			at = b
			head = (b - way[2]).normalized() if off > 0.0 else head
		elif st == "back":
			along = 1.0 - smoothstep(0.0, 1.0, (phase - float(S.back_from)) / maxf(0.001, float(S.back_to) - float(S.back_from)))
		if along >= 0.0 and steered:
			var cw := SeaLanes.along(course, along)
			at = cw.at
			head = (cw.heading as Vector2) * (1.0 if st == "out" else -1.0)
		elif along >= 0.0:
			var total := 0.0
			for i in 3:
				total += (way[i] as Vector2).distance_to(way[i + 1])
			var left := along * total
			for i in 3:
				var seg := (way[i] as Vector2).distance_to(way[i + 1])
				if left <= seg or i == 2:
					at = (way[i] as Vector2).lerp(way[i + 1], clampf(left / maxf(0.001, seg), 0.0, 1.0))
					if seg > 0.001:
						head = ((way[i + 1] as Vector2) - (way[i] as Vector2)).normalized() * (1.0 if st == "out" else -1.0)
					break
				left -= seg
		live[int(r.id)] = true
		var lies := ""
		if not pa.is_empty() and not pb.is_empty():               # it backs off its berth and noses into the other one
			var h2 := moorings().heading(course, at, head, st, pa, pb)
			head = h2
			lies = "a" if st == "moored" else ("b" if st == "fishing" else "")
		var sails := "Afloat" if lies != "" else "Sailing"
		if _route_boats.has(int(r.id)) and is_instance_valid(_route_boats[int(r.id)]) and str(_route_boats[int(r.id)].get_meta("sails_set", sails)) != sails:
			_route_boats[int(r.id)].queue_free()                    # sails furled at a berth, set at sea
			_route_boats.erase(int(r.id))
		if not _route_boats.has(int(r.id)) or not is_instance_valid(_route_boats[int(r.id)]):
			var boat := PropKit.add(self, str(Routes.cfg.boats[r.boat].get("model", r.boat)), Vector3(at.x, 0.0, at.y), 0.0, sails)
			if boat == null:
				continue
			boat.name = "RouteBoat_%d" % int(r.id)
			boat.set_meta("sails_set", sails)
			if lies != "":
				moorings().tie(boat, pa if lies == "a" else pb)
			_route_boats[int(r.id)] = boat
			if float_boat.is_valid():
				float_boat.call(boat)
		var node: Node3D = _route_boats[int(r.id)]
		var rload := {}                                          # K4: loaded on the way out, empty coming home
		if st == "out" or (st == "moored" and phase < float(S.out_from)):
			rload[str(r.good)] = maxi(int(r.last), int(r.waiting))
		_show_cargo(node, str(Routes.cfg.boats[r.boat].get("model", r.boat)), rload)
		var tf := Transform3D(Basis(Vector3.UP, atan2(head.x, head.y)), Vector3(at.x, 0.0, at.y))
		if move_boat.is_valid():
			move_boat.call(node, tf)
		else:
			node.transform = tf
	for id in _route_boats.keys():
		if not live.has(id):
			if is_instance_valid(_route_boats[id]):
				_route_boats[id].queue_free()
			_route_boats.erase(id)


## M1: how much later than the first the nth route boat of the day sails, as a part of the day.
static func _route_late(nth: int) -> float:
	var L: Dictionary = HarbourMaster.cfg.sailing
	return float(L.late) * (nth % int(L.late_boats))


## E3: every route boat with its course and its berths, for boat_ways.gd: {"r", "course", "a", "b": its berths (or {}), "late"}.
func route_ends() -> Array:
	Routes.ready()
	var out := []
	var nth := 0
	for r in Routes.list:
		var da = _dock_of(int(r.from))
		var db = _dock_of(int(r.to))
		if da == null or db == null or Routes.is_land(r):
			continue
		var pa := moorings().spot("route:%d" % int(r.id))
		var pb := moorings().spot("visit:%d" % int(r.id))
		var both := not pa.is_empty() and not pb.is_empty()
		var off := 5.0 + 3.0 * (int(r.id) % 3)
		out.append({"r": r, "course": moorings().course(int(r.id), pa, pb) if both else sea_path(sea_end_of(da, off), sea_end_of(db, off)),
			"a": pa if both else {}, "b": pb if both else {}, "late": _route_late(nth)})
		nth += 1
	return out


## The dock of a town (its first), or null.
func _dock_of(tid: int):
	for s in services:
		if str(s.kind) == "dock" and int(s.get("town", 0)) == tid and not s.has("site"):
			return s
	for s in services:                                        # H2: no fixed dock: the town's first pier from the shore
		if is_landing(s) and str(s.kind) != "quay" and int(s.get("town", 0)) == tid:
			return s
	for s in services:                                        # Q3: else its first quay
		if is_landing(s) and int(s.get("town", 0)) == tid:
			return s
	return null


var route_pick := {"good": "fish", "to": -1, "boat": "gozzo", "from_store": "", "to_store": "", "every": 0, "land": false}   # what the dock's panel is about to set up (J4, K3)
var dock_tab := "routes"                                     # K3: which page of the dock's panel shows: boats / routes / found


## K3: the store houses of a town, as [{"key": its place as text, "name": "store house 2"}].
func town_stores(tid: int) -> Array:
	var out := []
	for sv in services:
		if Trades.cfg.get("stores", {}).has(sv.kind) and not sv.has("site") and int(sv.get("town", 0)) == tid:
			out.append({"key": str(sv.at), "name": "%s %d" % [str(Households.cfg.services[sv.kind].name), out.size() + 1]})
	return out


## K3: a store's name from its key ("" = the quay / the stalls).
func store_name(tid: int, key: String, none: String) -> String:
	for st in town_stores(tid):
		if str(st.key) == key:
			return str(st.name)
	return none


## K3: one route in two short lines for the dock's panel.
## M1: the name of the island a spot is on ("capraia"), or "" off the islands.
static func isle_name(at: Vector2) -> String:
	if land != "island" or Island.isles.is_empty():
		return ""
	return str(Island.isles[isle_at(at)].name)


## M1: the origin of the stone spot a place is by ("portoro", "slate"), or "" for ordinary rock.
static func stone_spot_origin(at: Vector2) -> String:
	if land != "island":
		return ""
	var best := ""
	var bd := float(Origins.cfg.origin_reach) if not Origins.cfg.is_empty() else 30.0
	for r in Island.resources("stone"):
		if r.has("origin"):
			var d := maxf(0.0, (r.at as Vector2).distance_to(at) - float(r.radius))
			if d <= bd:
				bd = d
				best = str(r.origin)
	return best


## M1: a town's day, before its stone goes into the stock: every quarry family's pieces take
## the origin of its quarry (the island's rock, or the special spot its house is by).
func stone_day(tid: int, stock_before: int) -> void:
	if not Origins.on:
		return
	Origins.ready()
	var b := Towns.book(tid)
	b["stone_origin"] = Origins.of_island(isle_name(b.at))
	Origins.settle(Origins.heap(b), stock_before, str(b.stone_origin))
	for m in (trade_by.get(tid, {}) as Dictionary).get("makers", []):
		if str(m.good) != "stone" or int(m.made) <= 0:
			continue
		var spot := stone_spot_origin(m.at)
		var counts: Dictionary = b.get("spot_pieces", {})
		for i in int(m.made):
			Origins.add(Origins.heap(b), Origins.quarried(spot, isle_name(m.at), int(counts.get(spot, 0))), 1)
			counts[spot] = int(counts.get(spot, 0)) + 1
		b["spot_pieces"] = counts


## M1: the stone a house is built of: the origin recorded when its town paid for it (the oldest
## unclaimed one), kept for the house from then on.
func house_stone(h: Dictionary) -> String:
	var pid := Play.plot_id(h)
	if not Play.stone_of.has(pid):
		var b := Towns.book(int(h.get("town", 0)))
		var hq: Array = b.get("home_stone", [])
		Play.stone_of[pid] = str(hq.pop_front()) if not hq.is_empty() else str(b.get("stone_origin", Origins.of_island(isle_name(h.m))))
	return str(Play.stone_of[pid])


## M6: the player approves one ready house. "" if it moved up, or why it did not.
func approve_upgrade(id: String) -> String:
	FreezeLog.cause("an upgrade approved")
	if not Upgrades.ready.has(id):
		return "This house is not ready to move up."
	var tid := int(house_town.get(id, 0))
	upgrade_short.erase(tid)
	Upgrades.approve(id)
	refresh(false)
	if BuildingWorks.has(id):                                # U1: paid; the builders are at work
		return ""
	if Upgrades.ready.has(id) or upgrade_short.has(tid):
		return str(upgrade_short.get(tid, "It could not move up."))
	return ""


## M6: every ready house of a town at once. Returns how many moved up.
func approve_all_upgrades(tid: int) -> int:
	FreezeLog.cause("an upgrade approved")
	var ids := ready_houses(tid)
	if ids.is_empty():
		return 0
	upgrade_short.erase(tid)
	for id in ids:
		Upgrades.approve(str(id))
	refresh(false)
	return ids.size() - ready_houses(tid).size()


## M6: the ids of a town's houses that are ready to move up.
func ready_houses(tid: int) -> Array:
	var out := []
	for id in Upgrades.ready:
		if int(house_town.get(id, 0)) == tid:
			out.append(id)
	return out


## M6: a small marker over each ready house.
var _ready_marks: Node3D = null
var _ready_seen := 0
func _draw_ready_marks() -> void:
	if _ready_marks != null:
		_ready_marks.queue_free()
		_ready_marks = null
	if not Play.on or Upgrades.auto or Upgrades.ready.is_empty():
		_ready_seen = 0
		return
	var M: Dictionary = Upgrades.cfg.mark
	_ready_marks = Node3D.new()
	_ready_marks.name = "ReadyMarks"
	add_child(_ready_marks)
	for h in plots.houses:
		if h.kind == "annex" or not Upgrades.ready.has(house_id(h)):
			continue
		var l := Label3D.new()
		l.text = str(M.text)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.fixed_size = false
		l.pixel_size = float(M.size)
		l.font_size = 64
		l.outline_size = 16
		l.modulate = Color(M.colour[0], M.colour[1], M.colour[2])
		l.position = _v3(h.m, float(h.get("floor_y", 0.0)) + float(int(h.floors)) * 3.0 + 1.5 + float(M.above))
		_ready_marks.add_child(l)
	var n := Upgrades.ready.size()
	if n > _ready_seen and game_ui:
		game_ui.toast("%d house%s ready to upgrade. Click one, or the well for all of them." % [n, " is" if n == 1 else "s are"])
	_ready_seen = n


## M4: a town's lime kilns burn a day's stone and wood into lime. What they did is kept in
## book.kiln_last for the kiln's pop-up.
func lime_day(tid: int) -> void:
	var b := Towns.book(tid)
	var kilns := (b.get("kept", []) as Array).count("lime_kiln")
	var r := Lime.burn(b.stock, kilns, b.get("limits", {}), b.get("reserves", {}))
	b["kiln_last"] = r
	if int(r.made) > 0:
		Records.note(tid, "lime", "kiln_made", int(r.made))
		Records.note(tid, "stone", "kiln", int(r.stone))
		Records.note(tid, "wood", "kiln", int(r.wood))
	kiln_smoke_update(tid)


## The lime kilns smoke, and glow in the mouth, only on days they burned: a town whose kilns made lime
## today shows that many kilns working (book.kiln_last: kilns minus idle ones). tid = -1: every town.
## --kilnsmoke: every kiln smokes (for pictures).
func kiln_smoke_update(tid := -1) -> void:
	var by_town := {}
	for c in services_node.get_children():
		if c.is_queued_for_deletion() or not c.has_node("Smoke") or str(c.get_meta("svc_kind", "")) != "lime_kiln":
			continue
		var t := owner_town(c.get_meta("svc_at"))
		if tid >= 0 and t != tid:
			continue
		if not by_town.has(t):
			by_town[t] = []
		by_town[t].append(c.get_node("Smoke"))
	for t in by_town:
		var working := 0
		if flag("--kilnsmoke"):
			working = (by_town[t] as Array).size()
		elif Play.on and int(t) >= 0 and Lime.on:
			var kl: Dictionary = Towns.book(int(t)).get("kiln_last", {})
			if int(kl.get("made", 0)) > 0:
				working = (Towns.book(int(t)).get("kept", []) as Array).count("lime_kiln") - int(kl.get("idle", 0))
		var i := 0
		for ks in by_town[t]:
			(ks as KilnSmoke).set_working(i < working)
			i += 1


## L1: the ground heights under a piazza at `at`, as the land made them.
func level_heights(at: Vector2) -> Array:
	return Levelling.spots(at).map(func(p): return height_raw(p.x, p.y))


## L1: stone it takes to level a piazza at `at` (at the average height, or at `y`).
func level_cost(at: Vector2, y := NAN) -> int:
	if not Levelling.on or not hill:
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
	for s in services:                                        # G3 (v1.356): a well stands on its piazza's level. (It kept the height of the ground it was placed on: raised three times, its piazza had buried it.)
		if s.has("pad_y") and Towns.has_piazza(str(s.kind)) and hill:
			s["y"] = float(s.pad_y) if Levelling.on else height_raw(s.at.x, s.at.y)
	if not Levelling.on or not hill:
		return
	for s in services:
		if s.has("pad_y") and Towns.has_piazza(str(s.kind)):
			Levelling.pads.append(pad_of(s.at, float(s.pad_y)))
	for s in services:                                        # Q1: a quay's deck is flat ground too
		if str(s.kind) == "quay" and s.has("poly"):
			Levelling.pads.append({"at": s.at, "r": float(s.far) + 0.01, "y": float(s.y_deck), "poly": PackedVector2Array(s.poly), "cut": 0.12, "back": float(Quay.cfg.look.cut_back)})
	Levelling.pads_new()


## Follow-on B: the levelled platform of a piazza, for Levelling: a circle, or its own outline.
func pad_of(at: Vector2, y: float) -> Dictionary:
	var sh := Towns.shape_of(at)
	if sh.is_empty():
		return {"at": at, "r": Levelling.radius(at), "y": y}
	var g := PackedVector2Array()                             # the same 48 directions the walls are drawn in
	for k in 48:
		var a := TAU * k / 48.0
		g.append(at + Vector2.from_angle(a) * (Towns.rim(at, a) + float(Levelling.cfg.margin)))
	var far := 0.0
	for q in g:
		far = maxf(far, at.distance_to(q))
	return {"at": at, "r": far + 0.01, "y": y, "poly": g}


## Follow-on B: every well's piazza gets its outline from the ground (kept with the well, so it is
## saved); worked out again when its size changes. Ground before levelling (height_raw).
## P1: the piazza model for this well, or {} (data/piazza_models.json; off unless switched on).
static var piazza_models := {}
static func piazza_model(s: Dictionary) -> Dictionary:
	if piazza_models.is_empty():
		piazza_models = JSON.parse_string(FileAccess.get_file_as_string("res://data/piazza_models.json"))
		var a := OS.get_cmdline_user_args()
		if a.has("--piazzamodel"):
			piazza_models.on = true
		if a.has("--nopiazzamodel"):
			piazza_models.on = false
	if not bool(piazza_models.on) or not Towns.is_well(str(s.get("kind", ""))) or s.has("site"):
		return {}
	for M in piazza_models.models:
		if (s.at as Vector2).distance_to(Vector2(float(M.at[0]), float(M.at[1]))) < float(M.near):
			return M
	return {}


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


func _shape_piazzas() -> void:
	if not Towns.natural() or not hill:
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
		var ents := PiazzaShape.entries(base, piazza_lanes(), float(C.get("entry_merge", 2.5)), float(C.get("entry_reach", 6.0))) if bool(C.get("meet_lanes", false)) else []   # v1.165
		var sig := str(ents.map(func(e): return [snappedf((e.p as Vector2).x, 0.1), snappedf((e.p as Vector2).y, 0.1)]))
		if not (s.has("piazza_poly") and str(s.get("lanes_sig", "")) == sig):
			s["piazza_poly"] = PiazzaShape.meet(base, s.at, ents, C) if not ents.is_empty() else base.duplicate()
			var poly: PackedVector2Array = s.piazza_poly
			var kept := []
			for e in ents:                                        # each arrival at the corner it got (or where it meets the edge)
				var ep: Vector2 = e.p
				for v in poly:
					if ep.distance_to(v) < float(C.get("entry_bump", 1.0)) + 0.6:
						ep = v
				kept.append([ep.x, ep.y, (e.out as Vector2).x, (e.out as Vector2).y, int(e.get("lane", -1)), int(e.get("end", 0))])
			s["lane_entries"] = kept
			s["lanes_sig"] = sig
			Towns.set_shape(s.at, s.piazza_poly)
		for e in s.get("lane_entries", []):                      # a lane that stopped short is drawn on to its corner
			if e.size() > 5 and int(e[4]) >= 0:
				var jn: Dictionary = joins.get(int(e[4]), {})
				jn[-1 if int(e[5]) > 0 else 0] = Vector2(float(e[0]), float(e[1]))
				joins[int(e[4])] = jn
	plots.joins = joins


## v1.169 (Adam, issue 5): every well's piazza, for the planner: its outline (natural or round) as a frontage
## that plots face onto, with the edges that open to the sea or fall away left without plots, and the
## piazza (grown by services.clear) as ground no plot may cover. Numbers: plots.json piazza_front.
func _set_piazza_fronts() -> void:
	plots.fronts = []
	plots.keep_out = []
	var PF: Dictionary = plots.cfg.get("piazza_front", {})
	if not bool(PF.get("on", false)) or not Play.on or flag("--nopiazzaplots"):
		return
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
	if bool(PF.get("fit_round_buildings", true)):            # plots are fitted round every placed building, not laid and then set aside
		for s in services:
			if not Towns.has_piazza(str(s.kind)) and not s.has("site"):
				plots.keep_out.append_array(service_shapes(s, float(Households.cfg.services.clear)))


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
	if Levelling.on and hill and s.has("pad_y"):               # L1: the bigger platform's levelling, less what was paid
		var was := level_cost(s.at, float(s.pad_y))
		Towns.well_r[Towns._rkey(s.at)] = float(nx.r)
		stone += maxi(0, level_cost(s.at, float(s.pad_y)) - was)
		Towns.set_radii(services)
	if Play.on and (stone > int(b.stock.get("stone", 0)) or int(nx.coin) > int(b.purse)):
		return "A piazza of %d m² takes %d stone and %d coin; %s has %d stone and %d coin." % [Towns.area_of(float(nx.r)), stone, int(nx.coin), str(b.name), int(b.stock.get("stone", 0)), int(b.purse)]
	var taken := approved_under(ring) if Play.on else []
	if not taken.is_empty() and _grow_warn != s.at:
		_grow_warn = s.at
		return "That would take %d approved plot%s with no house yet. Press again to give %s up." % [taken.size(), "" if taken.size() == 1 else "s", "it" if taken.size() == 1 else "them"]
	_grow_warn = Vector2.INF
	for h in taken:
		Play.unapprove(h)
	if Play.on:
		Origins.spend(b, stone)
		b.stock["stone"] = int(b.stock.get("stone", 0)) - stone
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
	var hs := level_heights(s.at)
	var y := Levelling.clamp_y(hs, float(s.pad_y) + (1.0 if up else -1.0) * float(Levelling.cfg.nudge))
	if is_equal_approx(y, float(s.pad_y)):
		if not up and y > float(Levelling.spread(hs).lo) + 0.01:
			return "The piazza is already as low as it goes: lower, and the waves would wash over it."   # G3
		return "The piazza is already at the %s ground under it." % ("highest" if up else "lowest")
	var more := maxi(0, Levelling.cost(hs, y) - Levelling.cost(hs, float(s.pad_y)))
	var b := Towns.book(int(s.get("town", 0)))
	if Play.on and more > int(b.stock.get("stone", 0)):
		return "That takes %d more stone and %s has %d." % [more, str(b.name), int(b.stock.get("stone", 0))]
	if Play.on and more > 0:
		Origins.spend(b, more)
		b.stock["stone"] = int(b.stock.stone) - more
		Records.note(int(s.get("town", 0)), "stone", "building", more)
	Levelling.carry(services, float(s.pad_y), y, func(o): return o != s and Towns.on_piazza(s.at, o.at))   # G3: a shrine, a stall, an osteria's tables
	s["pad_y"] = y
	_save_services()
	refresh(true)
	return ""


## S5: what a home in this town pays to move up to `level`: households.json's cost, the lime
## (M4), and no roof tiles where the town roofs in slate (it holds slate stone; Origins).
func upgrade_cost_in(tid: int, level: int) -> Dictionary:
	var cost := Lime.with_lime(Households.upgrade_cost(level), level)
	if cost.has("tiles") and Towns.on and Origins.on and Origins.roof_for(Towns.book(tid)) == "slate":
		cost = cost.duplicate()
		cost.erase("tiles")
	return cost


## S1: a town's works (the mill) turn the day's stored goods into others. What they did is
## kept in book.works_last for their pop-ups.
func works_day(tid: int) -> void:
	var b := Towns.book(tid)
	var spare := {}                                          # S4: the share of the day's catch set aside for the works
	var dg: Dictionary = trade_by.get(tid, trade if tid == Towns.active else {}).get("goods", {})
	for g in dg:
		spare[g] = int(dg[g].get("set_aside", 0))
	var r := Works.day(b.stock, b.get("kept", []), b.get("limits", {}), b.get("reserves", {}), spare)
	b["works_last"] = r
	for kind in r:
		var W: Dictionary = Works.cfg.works[kind]
		for g in r[kind].made:
			Records.note(tid, str(g), str(W.made_reason), int(r[kind].made[g]))
		for g in r[kind].used:
			Records.note(tid, str(g), str(W.used_reason), int(r[kind].used[g]))


## M4: is this house bare stone (level 1, lime on, Local materials on)?
func house_bare(h: Dictionary) -> bool:
	return Play.on and Origins.looks and Lime.bare(int(h.get("level", 1)))


## M2: the roof of a house: slate if its town held slate the day it was built, else tiles.
func house_roof(h: Dictionary) -> String:
	var pid := Play.plot_id(h)
	if not Play.roof_of.has(pid):
		Play.roof_of[pid] = Origins.roof_for(Towns.book(int(h.get("town", 0))))
	return str(Play.roof_of[pid])


## M2: the stone a house shows ("" = none: Local materials is off, or not a game).
func look_stone(h: Dictionary) -> String:
	return house_stone(h) if Play.on and Origins.looks else ""


## M3: the clay a town's pots are made of: the clay bank nearest its first clay digger's house,
## or with no digger the bank nearest its well. {} with no clay bank in the sea.
func town_clay(tid: int) -> Dictionary:
	var from: Vector2 = Towns.book(tid).at
	for h in plots.houses:
		if str(h.get("function", "home")) == "clay_digger" and int(house_town.get(house_id(h), 0)) == tid:
			from = h.m
			break
	var best := {}
	for r in Island.resources("clay"):
		if best.is_empty() or (r.at as Vector2).distance_to(from) < (best.at as Vector2).distance_to(from):
			best = r
	return best


func clay_colour(tid: int) -> Color:
	var c := town_clay(tid)
	if c.is_empty() or not c.has("colour"):
		return Color(0.74, 0.40, 0.26)
	return Color(c.colour[0], c.colour[1], c.colour[2])


## M2: PropKit colours for a placed building: its stone parts tinted, its roof slate or tile.
func building_colours(s: Dictionary) -> Dictionary:
	if not (Play.on and Origins.looks) or not s.has("stone"):
		return {}
	var L: Dictionary = Origins.cfg.looks
	var out := {"_tint": Origins.tint(str(s.stone), float(L.building_mix)), "_slots": L.slots}
	if str(s.get("roof", "tile")) == "slate":
		out["_slate"] = L.roof_slots
	return out


## Plan T1 (v1.201): what a town has promised to building already under way: {good: n}. Houses the player has
## approved to move up (their upgrade's goods) and the stone its founding sites still want. Everything else is
## paid at once when it is built, so it is never owed.
func bar_promised(tid: int) -> Dictionary:
	var lists := []
	for pp in promised_places(tid):
		lists.append({"cost": pp.cost})
	return TownBar.promised(lists)


## ---- Plan G1 (v1.204): changing suggested plots by hand. Rules and state in plot_edit.gd; this is the
## tool's input, its drawing, and the cheap re-plan after each change.
var edit_mi: MeshInstance3D
var edit_drag := -1                      # the corner being dragged (-1 = none)
var edit_ghost := []                     # the outline under the mouse while dragging
var edit_ghost_why := ""                 # why it may not be so ("" = it may)
var edit_last_ok := []                   # the last outline of this drag that may be kept
var replan_ms := 0                       # how long the last cheap re-plan took
var _zd_planning := []                   # plot drawing D2: the zones the planner is filling right now


## The stored plots the planner works round: approved and built ones, and (G1) hand-made ones and bare ground.
func _plan_fixed() -> Array:
	var out: Array = Play.fixed_list() if Play.on and Play.fix_on else []
	if Play.on and PlotEdit.on():
		out = out + PlotEdit.fixed_extra(Play.fixed)
	if zd_on():                                               # plot drawing: the zones' planned houses
		out = out + PlotDraw.fixed_extra(Play.fixed)
	return out


## After the planner ran: a hand-made plot that a lane now cuts goes back to the planner, and the game says so.
func _after_plan() -> void:
	if zd_on() and _zd_roads_arrive():                        # plot drawing D4: a road reached planned houses: plan round them as they are now
		plots.fixed = _plan_fixed()
		plots.generate()
	if Play.on and PlotEdit.on() and not PlotEdit.hand.is_empty():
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
	Suggest.clear(Towns.active if Play.on else 0)
	replan_plots()
	_ask_say(str(Suggest.cfg.words.cleared))


## P1 (v1.220): with "Suggest plots: when asked", lanes far from every asked stretch are not planned at all.
func _ask_lines() -> void:
	plots.want_line = Callable(Suggest, "near_line") if Play.on and Suggest.asked() and not zd_on() else Callable()
	plots.zone_only = zd_on()                                 # plot drawing D2: with the switch on, plots only where a zone asks
	plots.zones = _zd_planning
	PlotDraw.ready()
	plots.zone_slack = float(PlotDraw.cfg.zone_slack_m)


## P1: the planned plots with the suggestions nobody asked for taken out. Stored (approved, built,
## hand-changed) plots, cottages and plots with a family always stay; a piece added to a house goes with it.
func asked_only(list: Array) -> Array:
	if not Play.on or not Suggest.asked():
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
func plot_town(h: Dictionary) -> int:
	var at: Vector2 = h.m if h.has("m") else (h.c as Vector2)
	var i := Towns.town_of(at, services)
	return int(services[i].get("town", 0)) if i >= 0 else 0


## Plan the plots again and redraw only their outlines: no house, lane or town is drawn again (what the
## speed review found slow). The built houses are untouched: they are stored plots, which the planner
## hands back as they are.
func replan_plots() -> void:
	var t0 := Time.get_ticks_msec()
	var built: Array = plots.houses
	var rows: Array = plots.yard_rows                         # plot drawing: the yards are drawn from the last whole plan, so they are kept with its houses
	_set_piazza_fronts()
	plots.fixed = _plan_fixed()
	_ask_lines()
	plots.yards_on = not zd_on()
	plots.generate()
	plots.yards_on = true
	if zd_on():
		plots.yard_rows = rows
	_after_plan()
	_planned = asked_only(plots.houses)
	_plan_key_was = _plan_key()
	Play.fix_plots(_planned, plots.strips)
	_usable = _keep_watered(_keep_clear(_planned))
	var st := Play.settle(_usable, plots.paths[0].pts[0] if plots.paths.size() > 0 else Vector2.ZERO, func(h: Dictionary) -> int: return Households.family_floors(int(hh.get("house_level", {}).get(house_id(h), 1))))
	_empty = st.empty
	plots.houses = built
	_route_obs = null
	replan_ms = Time.get_ticks_msec() - t0
	_draw_empty()
	_households_panel()
	_status()
	if zd_fill_mi != null:
		_zd_draw_all()                                         # plot drawing: the zones' houses follow
	if game_ui:
		game_ui.update()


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


func edit_hint() -> String:
	if edit_drag >= 0 and edit_ghost_why != "":
		return PlotEdit.say("refused", "", {"why": edit_ghost_why})
	var n := edit_picked().size()
	if PlotEdit.picked_bare != "":
		return str(PlotEdit.cfg.words.bare_tip)
	return PlotEdit.say("none") if n == 0 else (PlotEdit.say("one") if n == 1 else PlotEdit.say("many", n))


## What the tool's buttons depend on, as one string (so game_ui builds them again only when it changes).
func edit_key() -> String:
	if tool != "edit":
		return ""
	return "%s|%s|%d|%s" % [",".join(PackedStringArray(PlotEdit.picked)), PlotEdit.picked_bare, PlotEdit.undo.size(), (edit_merge_why() + edit_recut_why(-1) + edit_recut_why(1)) if PlotEdit.picked.size() > 1 else ""]


func _edit_outline(mb: MeshBuilder, poly: Array, half: float, y: float, col: Color) -> void:
	for k in poly.size():
		var a: Vector2 = poly[k]
		var b: Vector2 = poly[(k + 1) % poly.size()]
		if a.distance_to(b) < 0.01:
			continue
		var n := Vector2(-(b - a).y, (b - a).x).normalized() * half
		mb.quad("preview", _g3(a - n, y), _g3(a + n, y), _g3(b + n, y), _g3(b - n, y), Vector3.UP, col)


func _edit_col(name: String) -> Color:
	var a: Array = PlotEdit.cfg.colours[name]
	return Color(a[0], a[1], a[2], a[3])


## The picked plots in yellow, the corners of a single one as handles, the dragged shape in white or red,
## and (while the tool is on) the ground left bare.
func _draw_edit() -> void:
	if edit_mi == null:
		if not is_inside_tree():
			return
		edit_mi = MeshInstance3D.new()
		edit_mi.name = "PlotEdit"
		edit_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(edit_mi)
	var mb := MeshBuilder.new()
	if tool == "edit" and Play.on and PlotEdit.on():
		for id in PlotEdit.bare:
			_edit_outline(mb, PlotEdit.bare[id].poly, 0.07 if str(id) != PlotEdit.picked_bare else 0.16, 0.12, _edit_col("bare") if str(id) != PlotEdit.picked_bare else _edit_col("picked"))
		var mine := edit_picked()
		for h in mine:
			var q: Array = h.poly
			for k in range(1, q.size() - 1):
				mb.tri("preview", _g3(q[0], 0.11), _g3(q[k], 0.11), _g3(q[k + 1], 0.11), Vector3.UP, _edit_col("picked_fill"))
			_edit_outline(mb, q, 0.14, 0.13, _edit_col("picked"))
		if mine.size() == 1:
			for q in mine[0].poly:
				_dot(mb, q, 0.55, _edit_col("handle"))
		if not edit_last_ok.is_empty():
			_edit_outline(mb, edit_last_ok, 0.1, 0.16, _edit_col("ok"))
		if not edit_ghost.is_empty() and edit_ghost_why != "":
			_edit_outline(mb, edit_ghost, 0.1, 0.17, _edit_col("bad"))
	if tool == "suggest" and not ask_preview.is_empty():          # P1: the stretch being asked for lights up on its side
		var pts: PackedVector2Array = ask_preview.pts
		var sd := float(ask_preview.side)
		for k in pts.size() - 1:
			var d := (pts[k + 1] - pts[k]).normalized()
			var n := Vector2(-d.y, d.x) * (1.0 if Suggest.side_of(pts, pts[k] + Vector2(-d.y, d.x)) == sd else -1.0)
			var a0 := pts[k] + n * 1.6
			var b0 := pts[k + 1] + n * 1.6
			var a1 := pts[k] + n * 4.5
			var b1 := pts[k + 1] + n * 4.5
			mb.quad("preview", _g3(a0, 0.15), _g3(b0, 0.15), _g3(b1, 0.15), _g3(a1, 0.15), Vector3.UP, _edit_col("ok"))
	edit_mi.mesh = mb.commit({"preview": preview_mat})


## Plan T3 (v1.203): where a town's promised goods are owed, as [{"at", "cost": {good: n}}]: each house
## approved to move up, and each founding site it is sending stone to. The same list bar_promised sums.
func promised_places(tid: int) -> Array:
	var out := []
	var at_of := {}
	for h in plots.houses:
		if str(h.get("kind", "")) != "annex":
			at_of[house_id(h)] = h.m
	for id in Upgrades.ready:
		if int(house_town.get(id, 0)) == tid and Upgrades.may(str(id), int(Upgrades.ready[id].level)) and at_of.has(id):
			var cost: Dictionary = Towns.trim(upgrade_cost_in(tid, int(Upgrades.ready[id].level)), tid)
			var times := maxi(1, int(Upgrades.ready[id].get("n", 1))) if not Households.ladder() else 1
			var c2 := {}
			for g in cost:
				c2[g] = int(cost[g]) * times
			out.append({"at": at_of[id], "cost": c2})
	for sv in services:
		if sv.has("site") and int(sv.site.get("from", -1)) == tid:
			out.append({"at": sv.at, "cost": {"stone": int(Founding.wants(sv.site).stone)}})
	return out


## Plan T3: the way a load goes between two spots, along the lanes and paving where they join them, else
## straight. Uses the lanes land routes already keep (land_way_at); looked up once a pair of ends.
func track_way(a: Vector2, b: Vector2) -> PackedVector2Array:
	walk_facts()                                              # (F1: forgets the ways found on another map)
	var key := "t%s>%s" % [str(a.snapped(Vector2.ONE)), str(b.snapped(Vector2.ONE))]
	if not _land_ways.has(key):
		var w := Movers.route(walk_map(), a, b)
		_land_ways[key] = w if w.size() >= 2 else PackedVector2Array([a, b])
	return _land_ways[key]


## Live goods L1b: the food panel's facts for town `tid`: its families' needs and each food with the number
## the town has now (in store, on its stalls, in its stock; goods on the old daily sum show what was left
## when the day was settled). Updates the foods seen.
func food_panel_lines(tid: int) -> Array:
	var town_of := {}
	for h in plots.houses:
		town_of[house_id(h)] = int(h.get("town", 0))
	var fams := []
	for hid in fam_by_house:
		if int(town_of.get(hid, -1)) == tid:
			fams.append_array(fam_by_house[hid])
	var now := {}
	var work: Dictionary = trade_by.get(tid, {})
	for st in work.get("stalls", []):
		var k := Records.day_key(str(st.good))
		now[k] = int(now.get(k, 0)) + maxi(0, int(st.stock) - int(st.sold))
	for so in work.get("stores", []):
		var left: Dictionary = so.get("left", so.get("stock", {}))
		for g in left:
			now[Records.day_key(str(g))] = int(now.get(Records.day_key(str(g)), 0)) + int(left[g])
	var stock: Dictionary = Towns.book(tid).get("stock", {})
	var foods := []
	for g in Trades.cfg.goods:
		if g == "about" or not Records.is_food(str(g)):
			continue
		var n := int(now.get(str(g), 0)) + (int(stock.get(g, 0)) if bool(Trades.cfg.goods[g].get("kept", false)) else 0)
		if str(g) == "fish" and Play.on and LiveFish.on() and LiveFish.towns.has(tid):   # L5: the fish in the town's stores and on its stalls now
			n = 0
			var LT: Dictionary = LiveFish.towns[tid]
			for pk in LT.places:
				if str(pk).begins_with("store:") or str(pk).begins_with("stall:"):
					n += LiveFish.held(LT, str(pk))
		if n > 0:
			Records.foods_seen[str(g)] = true
		foods.append({"key": str(g), "n": n, "name": Records.name_of(str(g)).capitalize()})
	return TownBar.food_lines(fams, GameUI.cfg.need_groups.food, foods, Records.foods_seen)


## Live goods L1: the card words for the tracked good's trips into and out of a place, such as "Fish to the
## store house: slow, a long walk with steps". Read from what the map shows (TrackView.last), so empty when
## no good is tracked.
func track_trip_words(at: Vector2, here: String) -> PackedStringArray:
	var out := PackedStringArray()
	if Track.good == "" or track_view == null:
		return out
	var nm := Records.name_of(Track.good).capitalize()
	for t in Track.words_at(track_view.last, at):            # L1b: the words that used to stand on the mark
		out.append(str(t))
	var lines: Array = track_view.last.get("lines", [])
	for ln in lines:
		var p: PackedVector2Array = ln.path
		if bool(ln.get("sea", false)) or not ln.has("effort"):
			continue
		if p[p.size() - 1].distance_to(at) < 1.0:
			out.append(Track.trip_words(nm, "the " + here.to_lower(), float(ln.effort), float(ln.get("climb_share", 0.0))))
		elif p[0].distance_to(at) < 1.0:
			out.append(Track.trip_words(nm, _place_name(p[p.size() - 1]), float(ln.effort), float(ln.get("climb_share", 0.0)), false))
	if not out.is_empty():
		out.insert(0, str(Track.cfg.words.card_head).replace("{good}", nm))
	return out


func _place_name(at: Vector2) -> String:
	for sv in services:
		if (sv.at as Vector2).distance_to(at) < 1.0:
			return "the " + str(Households.cfg.services[str(sv.kind)].name).to_lower()
	return "a house"


## Plan T3: everything about one good in one town that Track.marks needs, as plain facts, read from what
## the day's rules already worked out (the latest records, the day's trade, the stock, the routes).
func track_facts(tid: int, key: String) -> Dictionary:
	Records.ready()
	var b := Towns.book(tid)
	var F := {"town": tid, "reasons": Records.cfg.idle, "makers": [], "users": [], "stalls": [], "stores": [], "doors": [], "sites": [], "queue": [], "idle": [], "hauls": []}
	var stored := Records.is_stored(key)
	var idx := []
	for i in services.size():
		if int(services[i].get("town", 0)) == tid:
			idx.append(i)
	var spot: Vector2 = b.at                                  # where the town's stored goods lie: its first store house, else the heap at the well
	for i in idx:
		if Trades.cfg.get("stores", {}).has(str(services[i].kind)) and not services[i].has("site"):
			spot = services[i].at
			break
	var at_of := {}
	for h in plots.houses:
		if str(h.get("kind", "")) != "annex":
			at_of[house_id(h)] = h.m
	var days: Array = Records.days.get(tid, [])
	var made_at := {}
	if not days.is_empty():
		for m in days[-1].get("makers", []):
			if str(m.get("key", "")) == key and m.has("at"):
				F.makers.append({"at": m.at, "made": int(m.get("made", 0)), "id": str(m.get("id", ""))})
				made_at[str(m.get("id", ""))] = int(made_at.get(str(m.get("id", "")), 0)) + int(m.get("made", 0))
		for u in days[-1].get("users", []):
			if str(u.get("key", "")) == key and u.has("at"):
				F.users.append({"at": u.at, "used": int(u.get("used", 0))})
	for w in Records.latest_idle_for([tid], key):
		if w.has("at") and w.at is Vector2:
			F.idle.append({"at": w.at, "reason": str(w.reason), "n": int(w.get("left", int(w.get("n", 0)) if (str(w.get("id", "")).begins_with("route ") or str(w.get("id", "")).begins_with("service ") or str(w.get("id", "")) == "sites") else 0)), "soft": bool(w.get("soft", false))})   # n = the goods lying there, where the rules count goods (a maker's entry counts families)
	var work: Dictionary = trade_by.get(tid, {})
	var stalls: Array = work.get("stalls", [])
	if not stored:
		for st in stalls:
			if Records.day_key(str(st.good)) != key or int(st.service) >= idx.size():
				continue
			var sat: Vector2 = services[idx[int(st.service)]].at
			F.stalls.append({"at": sat, "stock": int(st.stock), "sold": int(st.sold)})
		for tr in work.get("trips", []):                     # live goods L1: each maker's trip, from the house that made the goods to the store house or stall it went to
			if Records.day_key(str(tr.good)) != key or not at_of.has(str(tr.id)):
				continue
			var si := int(tr.get("store", tr.get("stall", -1)))
			if si >= 0 and si < idx.size():
				F.hauls.append({"path": track_way(at_of[str(tr.id)], services[idx[si]].at), "n": int(tr.n), "kind": "store" if tr.has("store") else "stall"})
		for so in work.get("stores", []):
			if int(so.service) >= idx.size():
				continue
			var oat: Vector2 = services[idx[int(so.service)]].at
			var n := 0
			for g in so.get("left", so.get("stock", {})):
				if Records.day_key(str(g)) == key:
					n += int(so.get("left", so.get("stock", {}))[g])
			if n > 0:
				F.stores.append({"at": oat, "n": n})
			for gk in so.get("gave", {}):
				var k := int(str(gk).get_slice("/", 1))
				if Records.day_key(str(gk).get_slice("/", 0)) == key and k < stalls.size() and int(stalls[k].service) < idx.size() and int(so.gave[gk]) > 0:
					F.hauls.append({"path": track_way(oat, services[idx[int(stalls[k].service)]].at), "n": int(so.gave[gk])})
		for gt in gatherers(tid):                              # v1.281: from the trees to the house that picked there
			if Records.day_key(str(gt.good)) == key:
				F.hauls.append({"path": track_way(gt.spot, gt.home), "n": int(gt.n), "kind": "gather"})
		for d in work.get("doors", []):
			if Records.day_key(str(d.good)) == key:
				F.doors.append({"at": d.at, "sold": int(d.sold)})
	else:
		F["pool"] = {"at": spot, "n": int(b.stock.get(key, 0))}
		var waiting := {}
		var queue: Dictionary = b.get("carry_queue", {})
		for qk in queue:
			if str(qk).get_slice("/", 1) == key and int(queue[qk]) > 0 and at_of.has(str(qk).get_slice("/", 0)):
				F.queue.append({"at": at_of[str(qk).get_slice("/", 0)], "n": int(queue[qk])})
				waiting[str(qk).get_slice("/", 0)] = int(queue[qk])
		F.hauls.append_array(Track.input_hauls(spot, F.users, track_way))   # live goods L1: the store to each workshop (clay to the potter)
		for id in made_at:                                    # what the makers' houses sent to the town's store
			var went := int(made_at[id]) - int(waiting.get(id, 0))
			if went > 0 and at_of.has(id):
				F.hauls.append({"path": track_way(at_of[id], spot), "n": went})
		for pp in promised_places(tid):
			if int(pp.cost.get(key, 0)) > 0:
				F.sites.append({"at": pp.at, "n": int(pp.cost[key])})
		for wid in BuildingWorks.list:                          # U2: houses being made bigger: what has come there so far
			var ww: Dictionary = BuildingWorks.list[wid]
			if int(ww.get("town", 0)) != tid or not at_of.has(str(wid)) or int((ww.get("need", {}) as Dictionary).get(key, 0)) <= 0:
				continue
			if str(ww.get("why", "")) != "":
				F.idle.append({"at": at_of[str(wid)], "reason": str(ww.why), "n": 0, "soft": false})
			else:
				F.sites.append({"at": at_of[str(wid)], "n": int((ww.get("came", {}) as Dictionary).get(key, 0))})
			F.hauls.append({"path": track_way(works_spot(tid), at_of[str(wid)]), "n": int(ww.need[key]), "kind": "site"})
	if Play.on and LiveFish.on() and key == "fish" and LiveFish.towns.has(tid):   # L5: live fish: the numbers are what is there now
		_live_marks(F, tid)
	Routes.ready()
	for r in Routes.list:                                     # the routes that carry it from here, by sea or by land
		if int(r.from) != tid or str(r.good) != key or int(r.get("last", 0)) <= 0:
			continue
		if Routes.is_land(r):
			F.hauls.append({"path": track_way(route_end(int(r.from), str(r.get("from_store", ""))), route_end(int(r.to), str(r.get("to_store", "")))), "n": int(r.last)})
		else:
			var da = _dock_of(int(r.from))
			var db = _dock_of(int(r.to))
			if da != null and db != null:
				var off := 5.0 + 3.0 * (int(r.id) % 3)
				F.hauls.append({"path": sea_path(sea_end_of(da, off), sea_end_of(db, off)), "n": int(r.last), "sea": true})
	return F


## Plan T1: every number the top bar shows for a town, and the lines of its hover panels, as plain facts.
## The rules are in town_bar.gd; game_ui.gd draws this and nothing else.
func bar_facts(tid: int) -> Dictionary:
	TownBar.ready()
	var b := Towns.book(tid)
	var well: Vector2 = b.at
	var out := {"town": tid}
	# families
	var crews := 0
	var crew_at := []
	for sv in services:
		if sv.has("outpost") and int(sv.outpost.home) == tid:
			crews += int(sv.outpost.get("workers", 0))
			crew_at.append(sv.at)
	var jobless := jobless_homes(tid)
	var wrights := boatwrights(tid)
	var fam := Play.families(tid)
	var free := TownBar.free_families(jobless.size(), wrights.size(), crews)
	var by_trade := {}
	var jobs: Dictionary = trade_by.get(tid, {}).get("jobs", {})
	for id in jobs:
		by_trade[str(jobs[id])] = int(by_trade.get(str(jobs[id]), 0)) + int(Play.homes.get(id, 0))
	var free_at := []                                         # where the free families live, nearest the well first
	var free_ids := {}
	for id in jobless:
		if not wrights.has(id):
			free_ids[id] = true
	for h in plots.houses:
		if h.kind != "annex" and free_ids.has(Play.plot_id(h)):
			free_at.append(h.m as Vector2)
	free_at.sort_custom(func(p, q): return (p as Vector2).distance_to(well) < (q as Vector2).distance_to(well))
	out["families"] = {"total": fam, "free": free, "by_trade": by_trade, "boatwrights": wrights.size(), "crews": crews, "jobless": jobless.size(), "free_at": free_at}
	out["room"] = {"room": int(Play.room_by.get(tid, 0)), "waiting": int(Play.waiting_by.get(tid, 0))}
	# carriers
	var ct: Dictionary = Chain.carry_today(self, tid)
	out["carriers"] = {"on": not ct.is_empty(),
		"porters": TownBar.free_of(int(ct.get("porters", 0)), int(ct.get("busy_porters", 0))),
		"mules": TownBar.free_of(int(ct.get("mules", town_mules(tid))), int(ct.get("busy_mules", 0))),
		"carts": TownBar.free_of(int(ct.get("carts", 0)), int(ct.get("busy_carts", 0))),
		"waiting": int(ct.get("waiting", 0))}
	# boats
	var bb := boat_book(tid)
	var used := boats_used(tid)
	var doing := {}
	var names := town_names()
	for r in Routes.from_town(tid):
		if not Routes.is_land(r):
			(doing.get_or_add(str(r.boat), []) as Array).append("1 on the %s route to %s" % [str(r.good), str(names.get(int(r.to), "?"))])
	for sv in services:
		if sv.has("outpost") and int(sv.outpost.home) == tid:
			(doing.get_or_add(str(sv.outpost.boat), []) as Array).append("1 serving an outpost camp")
	if not boat_load.is_empty() and int(boat_load.from) == tid:
		(doing.get_or_add(str(boat_load.boat), []) as Array).append("1 loaded for a new town")
	var away := Chart.boats_away(tid)
	for k in away:
		if int(away[k]) > 0:
			(doing.get_or_add(str(k), []) as Array).append("%d away exploring" % int(away[k]))
	var fishing := int(trade_by.get(tid, {}).get("hulls_used", 0))
	if fishing > 0:
		(doing.get_or_add("gozzo", []) as Array).append("%d fishing" % fishing)
	var dock = _dock_of(tid)
	out["boats"] = {"list": TownBar.boats(TownBar.cfg.boats, bb.get("boats", {}), used), "doing": doing, "berths": berth_words(tid) if dock != null and berths_on else "",
		"at": (dock.at as Vector2) if dock != null else well, "has_dock": dock != null}
	# coin
	var change := int(b.get("last_rent", 0)) - int(b.get("last_upkeep", 0))
	var whole_day := false
	var days: Array = Records.days.get(tid, [])
	if not days.is_empty() and days[-1].get("goods", {}).has("coin"):
		var cg: Dictionary = days[-1].goods.coin
		change = int(cg.get("stock", 0)) - int(cg.get("start", 0))
		whole_day = true
	out["coin"] = {"purse": int(b.purse), "change": change, "whole_day": whole_day}
	# building materials
	var promised := bar_promised(tid)
	out["materials"] = TownBar.materials(TownBar.cfg.materials, b.stock, promised)
	# stuck
	var entries := Records.latest_idle([tid])
	if int(Play.waiting_by.get(tid, 0)) > 0 and int(Play.room_by.get(tid, 0)) <= 0:
		entries.append({"words": str(TownBar.cfg.words.no_room) % int(Play.waiting_by.get(tid, 0)), "at": well})
	if upgrade_short.has(tid):
		entries.append({"words": str(upgrade_short[tid]), "at": well})
	for r in Routes.from_town(tid):                            # a route waiting today, said even before the day's list is written
		if bool(r.get("no_berth", false)) or bool(r.get("no_depth", false)):
			entries.append({"words": route_lines(r, names).split("\n")[-1].strip_edges(), "at": (dock.at as Vector2) if dock != null else well})
	out["stuck"] = TownBar.stuck(entries)
	# the town
	var lv := int(b.get("level", 1))
	var n_levels: int = (Towns.cfg.town_levels.levels as Array).size()
	out["level"] = {"level": lv, "name": Towns.level_name(lv), "of": n_levels, "next": Towns.level_name(lv + 1) if lv < n_levels else "",
		"missing": Towns.level_missing(lv + 1, town_counts(tid), town_kinds(tid)) if lv < n_levels else [], "points": int(b.get("points", 0))}
	return out


var _haul_spot_memo := {}


## C3: where a town's goods leave from and land: its dock, or its well with no dock.
func haul_spot(tid: int) -> Vector2:
	var d = _dock_of(tid)
	var dh = _dockhouse_of(tid) if dockhouse_fixed() else null
	if dh != null and str(dh.get("on", "")) == "quay":         # Q3: on its quay, behind it
		var qy := quays().at(dh.at, 0.6)
		return (qy.at as Vector2) if not qy.is_empty() else (dh.at as Vector2)
	if dh != null and str(dh.get("on", "")) == "pier":         # H3: where the dockhouse's own dock or pier meets the shore
		var key := "%d:%d:%s" % [tid, services.size(), str(dh.at)]
		if _haul_spot_memo.has(key):
			return _haul_spot_memo[key]
		var best = null
		for grp in harbours():
			var mine := false
			for o in grp:
				mine = mine or Piers.dist(Piers.line_of(o, dock_length() - Piers.head()), dh.at) <= float(Piers.cfg.joined_within)
			if mine:
				for o in grp:
					if (str(o.kind) == "dock" or str(o.get("from", "")) == "shore") and (best == null or (o.at as Vector2).distance_to(dh.at) < (best.at as Vector2).distance_to(dh.at)):
						best = o
		if best != null:
			d = best
		if _haul_spot_memo.size() > 64:
			_haul_spot_memo.clear()
		_haul_spot_memo[key] = (d.at as Vector2) if d != null else (Towns.book(tid).at as Vector2)
	return (d.at as Vector2) if d != null else (Towns.book(tid).at as Vector2)


## C3: the effort of going overland between two towns (INF = the sea lies between).
func land_effort_between(a: int, b: int) -> float:
	var key := "%s>%s" % [str(haul_spot(a).snapped(Vector2.ONE)), str(haul_spot(b).snapped(Vector2.ONE))]
	if not _land_effort.has(key):                              # worked out once: it searches the island
		_land_effort[key] = Haul.land_effort(haul_spot(a), haul_spot(b), func(x: float, z: float) -> float: return PlotField.height(x, z))
	return float(_land_effort[key])


## N2 (v1.210): true when the two spots are on one island and no way by land joins them (a cliff
## stands between, as between Gorgona's two plains). Worked out once for each pair of spots.
func no_land_way(a: Vector2, b: Vector2) -> bool:
	if cliff_rule_off or not hill or not bool(plots.cfg.lane.get("cliff", {}).get("on", false)) or Island.which(a.x, a.y) != Island.which(b.x, b.y):
		return false
	var key := "%s>%s" % [str(a.snapped(Vector2.ONE)), str(b.snapped(Vector2.ONE))]
	if not _land_effort.has(key):
		_land_effort[key] = Haul.land_effort(a, b, func(x: float, z: float) -> float: return PlotField.height(x, z))
	return is_inf(float(_land_effort[key]))


var _land_effort := {}
var _land_ways := {}                        # carts plan D3: the ways by land found on the walking map


## Carts plan D3: where a land route starts or ends in a town: the named store house, else as haul_spot.
func route_end(tid: int, store_key := "") -> Vector2:
	if store_key != "":
		for sv in services:
			if str(sv.at) == store_key and int(sv.get("town", 0)) == tid:
				return sv.at
	return haul_spot(tid)


## Carts plan D3: the way by land between two spots along the drawn lanes and cart roads, over open ground
## where there is none (Haul.land_way). Worked out once, and again when a lane or a building changes.
func land_way_at(a: Vector2, b: Vector2) -> Dictionary:
	walk_facts()                                              # (F1: forgets the ways found on another map)
	var key := "%s>%s" % [str(a.snapped(Vector2.ONE)), str(b.snapped(Vector2.ONE))]
	if not _land_ways.has(key):
		_land_ways[key] = Haul.land_way(a, b, func(x: float, z: float) -> float: return PlotField.height(x, z), walk_map())
	return _land_ways[key]


## Carts plan D3: the way a land route between two towns takes today: straight, or with a changeover at a
## store house of either town when the sending town has a cart and no cart can go all the way.
func land_way_between(from_t: int, to_t: int, from_store := "", to_store := "") -> Dictionary:
	var a := route_end(from_t, from_store)
	var b := route_end(to_t, to_store)
	var straight := land_way_at(a, b)
	if not town_has_carts(from_t) or not is_inf(float(straight.cart)) or is_inf(float(straight.effort)):
		return straight
	var via := []
	for tid in [from_t, to_t]:
		for st in town_stores(tid):
			var at := route_end(tid, str(st.key))
			if at.distance_to(a) < 1.0 or at.distance_to(b) < 1.0:
				continue
			via.append({"name": str(st.name).to_lower(), "first": land_way_at(a, at), "then": land_way_at(at, b)})
	return Haul.with_change(straight, via)


static func _cap1(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)


## Carts plan D3: has this town a cart?
func town_has_carts(tid: int) -> bool:
	return services.any(func(s): return str(s.kind) == "cart_shed" and int(s.get("town", 0)) == tid and not s.has("site"))


## Carts plan D3: who carries a land route between these ends, in a few words, for the panel and the list.
func land_who(from_t: int, to_t: int, good: String, from_store := "", to_store := "") -> String:
	if not Haul.roads_on:
		return "porters and mules"
	var w := land_way_between(from_t, to_t, from_store, to_store)
	var L := Haul.by_land(1, good, float(w.effort), town_has_mules(from_t), w, town_has_carts(from_t))
	if not bool(L.get("can", false)):
		return "no way"
	var who := str(L.who)
	if who == "cart":
		return "by cart along the road, then mules and porters"
	if who.contains(", then"):
		return "by %s" % who
	if town_has_carts(from_t):
		return "mules and porters (no cart: steps or open ground break the way)" if town_has_mules(from_t) else "porters (no cart: steps or open ground break the way)"
	return "mules and porters" if town_has_mules(from_t) else "porters"


## C3: has this town mules?
func town_has_mules(tid: int) -> bool:
	return services.any(func(s): return Carrying.is_stable(str(s.kind)) and int(s.get("town", 0)) == tid and not s.has("site"))


## C3: the two lines of the route panel: the same load by land and by sea.
func route_compare(from_t: int, to_t: int, good: String, boat: String) -> String:
	var B: Dictionary = Routes.cfg.boats[boat]
	var units := RealCarry.hold_for(int(B.hold), good)          # RC2: stone takes 2 spaces
	var land := Haul.by_land(units, good, land_effort_between(from_t, to_t), town_has_mules(from_t))
	if Haul.roads_on:                                          # carts plan D3: along the roads, by cart where one joins the two ends
		var w := land_way_between(from_t, to_t, str(route_pick.from_store), str(route_pick.to_store))
		land = Haul.by_land(units, good, float(w.effort), town_has_mules(from_t), w, town_has_carts(from_t))
	var sea := Haul.by_sea(units, SeaLanes.length(sea_path(haul_spot(from_t), haul_spot(to_t))), RealCarry.hold_for(int(B.hold), good), _dock_of(from_t) != null, _dock_of(to_t) != null, dockhouse_level(from_t), dockhouse_level(to_t), good)
	return "%d %s: %s" % [units, str(Routes.cfg.goods[good].name), Haul.words(land, sea)]


func route_lines(r: Dictionary, names: Dictionary) -> String:
	if Routes.is_land(r):                                      # C3
		var lt := "%s: %s → %s, by land" % [str(Routes.cfg.goods[r.good].name).capitalize(), str(names.get(int(r.from), "?")), str(names.get(int(r.to), "?"))]
		if Haul.roads_on:                                        # carts plan D3
			lt += "\n%s, what they can carry each day, no upkeep" % _cap1(land_who(int(r.from), int(r.to), str(r.good), str(r.get("from_store", "")), str(r.get("to_store", ""))))
		else:
			lt += "\nPorters and mules, what they can carry each day, no upkeep"
		if int(r.last) > 0:
			lt += "; last day %d" % int(r.last)
			var by: Dictionary = r.get("by", {})
			var bits := PackedStringArray()
			for k in ["cart", "mule", "porter"]:
				if int(by.get(k, 0)) > 0:
					bits.append("%d by %s" % [int(by[k]), k])
			if Haul.roads_on and not bits.is_empty():
				lt += " (%s)" % ", ".join(bits)
		if int(r.get("short", 0)) > 0:
			lt += "; %d stayed behind" % int(r.short)
		return lt
	var B: Dictionary = Routes.cfg.boats[r.boat]
	var e := Routes.every(r)
	var day_good: bool = not Routes.stored(str(r.good)) and not Routes.is_coin(str(r.good))
	var plain := "purse" if Routes.is_coin(str(r.good)) else "stock"
	var t := "%s: %s → %s, %s" % [str(Routes.cfg.goods[r.good].name).capitalize(), store_name(int(r.from), str(r.get("from_store", "")), "quay" if day_good else plain), str(names.get(int(r.to), "a town")), store_name(int(r.to), str(r.get("to_store", "")), "stalls" if day_good else plain)]
	t += "
%s, up to %d a trip, every %s, %d coin a day" % [str(B.name).capitalize(), RealCarry.hold_for(int(B.hold), str(r.good)), "day" if e == 1 else "%d days" % e, Routes.route_upkeep(r)]
	if int(r.last) > 0:
		t += "; last trip %d" % int(r.last)
	if int(r.waiting) > 0:
		t += "; %d waiting" % int(r.waiting)
	if int(r.get("short", 0)) > 0:                             # C3
		t += "; %d stayed on the quay (no carrier)" % int(r.short)
	if Routes.no_dock_end(int(r.from), int(r.to), str(r.boat), docks_by_town()) >= 0:   # A3
		t += "\nSTOPPED: %s" % Routes.no_dock_words(Routes.no_dock_end(int(r.from), int(r.to), str(r.boat), docks_by_town()), names)
	elif bool(r.get("no_depth", false)):                       # H2
		t += "\nSTOPPED: %s." % Routes.no_depth_words(int(r.get("berth_town", r.from)), str(r.boat), names)
	elif bool(r.get("no_berth", false)):
		t += "\nWAITING: %s." % Routes.no_berth_words(int(r.get("berth_town", r.from)), names)
	return t


## K3: every boat that works for a town, in words, for the dock's Boats page.
func town_boat_lines(tid: int) -> String:
	var names := town_names()
	var t := PackedStringArray()
	var tr: Dictionary = trade_by.get(tid, trade if tid == Towns.active else {})
	var fishing := 0
	for id in tr.get("boats", {}):
		fishing += int(tr.boats[id])
	t.append("Fishing boats: %d" % fishing)
	var rs := Routes.from_town(tid)
	t.append("Route boats: %d%s" % [rs.size(), "" if rs.is_empty() else " (%d coin a day)" % Routes.upkeep(tid)])
	for r in rs:
		t.append("  %s: %s to %s" % [str(Routes.cfg.boats[r.boat].name), str(Routes.cfg.goods[r.good].name), str(names.get(int(r.to), "a town"))])
	var outs := 0
	for sv in services:
		if sv.has("outpost") and int(sv.outpost.home) == tid:
			outs += 1
			t.append("  %s to the %s: %d worker famil%s" % [str(Outposts.cfg.boats[sv.outpost.boat].name), str(Outposts.cfg.kinds[sv.outpost.kind].name), int(sv.outpost.workers), "y" if int(sv.outpost.workers) == 1 else "ies"])
	t.insert(t.size() - outs, "Outpost boats: %d" % outs)
	var vs := Voyages.list.filter(func(v): return int(v.get("from", -1)) == tid)
	t.append("Founding boats at sea: %d" % vs.size())
	for v in vs:
		t.append("  %s, lands in %d day%s" % [Voyages.words(str(v.boat), v.cargo, int(v.settlers)), int(v.days), "" if int(v.days) == 1 else "s"])
	if not boat_load.is_empty():
		t.append("A %s is loaded and waits for a site (New town page)." % str(Voyages.cfg.boats[boat_load.boat].name))
	return "\n".join(t)
var ship_note := ""
var _trade_ships := {}                  # town id -> the trading ship's node (J6)


## True if this town has a trade post standing (J6).
func has_trade_post(tid: int) -> bool:
	for s in services:
		if str(s.kind) == "trade_post" and int(s.get("town", 0)) == tid and not s.has("site"):
			return true
	return false


## J6: the end of a rent day at a town's trade post. What the town exports of the day's
## unsold goods is put by; when the ship is due it buys and sells. Returns the message, or "".
func trade_post_day(tid: int) -> String:
	TradePost.ready()
	if not bool(TradePost.cfg.on) or not has_trade_post(tid):
		return ""
	var b := Towns.book(tid)
	var left := {}
	var goods: Dictionary = trade_by.get(tid, trade if tid == Towns.active else {}).get("goods", {})
	for g in goods:
		if bool(Trades.cfg.goods.get(g, {}).get("kept", false)):   # S4: a good that keeps is in the stock, not left over
			continue
		left[g] = int(goods[g].get("left", 0)) + int(goods[g].get("no_stall", 0)) + int(goods[g].get("in_store", 0))   # K1: also what found no stall, or sits in a store house
	if not TradePost.day(TradePost.of(b), left):
		return ""
	var said := TradePost.words(TradePost.visit(b))
	return ("%s: " % str(b.name) if Towns.ids().size() > 1 and str(b.name) != "" else "") + said


## J6: the trading ship of each town with a trade post, on the day it calls: it sails in from
## the open sea to the end of the dock, lies there, and sails away (TradePost.ship_at has the rule).
func _sail_trade_ships() -> void:
	TradePost.ready()
	var S: Dictionary = TradePost.cfg.ship.sail
	var phase := day_phase()
	var live := {}
	for s in services:
		if str(s.kind) != "trade_post" or s.has("site"):
			continue
		var tid := int(s.get("town", 0))
		var post := TradePost.of(Towns.book(tid))
		var w := TradePost.ship_at(phase)
		if int(post.days) != int(TradePost.cfg.ship.every_days) - 1 or str(w.state) == "away":
			continue
		var W := trade_ship_way(tid)
		if W.is_empty():
			continue
		var out: Vector2 = W.out
		var way: PackedVector2Array = W.way                      # K2: in and out round the land; E3: each on its own side
		var at := way[way.size() - 1]
		var head := -out
		if str(w.state) == "in":
			var ci := SeaLanes.along(boat_ways().way("ship:%d" % tid, "out", way), smoothstep(0.0, 1.0, float(w.t)))
			at = ci.at
			head = ci.heading
		elif str(w.state) == "out":
			var co := SeaLanes.along(boat_ways().way("ship:%d" % tid, "back", way), 1.0 - smoothstep(0.0, 1.0, float(w.t)))
			at = co.at
			head = -(co.heading as Vector2)
		elif str(w.state) == "docked":
			head = Vector2(-out.y, out.x)                          # broadside to the dock's end
		live[tid] = true
		if not _trade_ships.has(tid) or not is_instance_valid(_trade_ships[tid]):
			var ship := PropKit.add(self, "leudo", Vector3(at.x, 0.0, at.y), 0.0, "Sailing")
			if ship == null:
				continue
			ship.name = "TradingShip_%d" % tid
			_trade_ships[tid] = ship
			if float_boat.is_valid():
				float_boat.call(ship)
		var node: Node3D = _trade_ships[tid]
		var sload := {}                                          # K4: it comes with what the town imports and leaves with what it exports
		for g in (post.get("import", {}) if str(w.state) == "in" else post.get("export", {})):
			sload[g] = 10
		_show_cargo(node, "leudo", sload)
		var t := Transform3D(Basis(Vector3.UP, atan2(head.x, head.y)), Vector3(at.x, 0.0, at.y))
		if move_boat.is_valid():
			move_boat.call(node, t)
		else:
			node.transform = t
	for tid in _trade_ships.keys():
		if not live.has(tid):
			if is_instance_valid(_trade_ships[tid]):
				_trade_ships[tid].queue_free()
			_trade_ships.erase(tid)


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
	if _dockhouse_of(tid) != null and _dockhouse_of(tid).has("dir") and dockhouse_fixed():   # H3: the ship comes in to the dockhouse
		out = (_dockhouse_of(tid).dir as Vector2).normalized()
	var way := sea_path(berth, berth + out * float(S.from_distance)).duplicate()
	way.reverse()
	return {"way": way, "out": out}


## How far through the day it is, 0 (dawn) to 1 (dusk): the day is one rent day (C1).
func day_phase() -> float:
	Coin.ready()
	return clampf(Coin.clock / maxf(1.0, float(Coin.cfg.rent.every_seconds)), 0.0, 1.0)


## The hour the top bar shows in the game: dawn to dusk over one rent day (C1).
func day_hour() -> float:
	return Coin.hour(day_phase())


## H2: is there open, deep water here for a round net of this radius: no rock, no breakwall or pier? Asked when a boat comes to its place.
func net_room(p: Vector2, wide: float) -> bool:
	for r in SeaRocks.all:
		if absf(float(r.p.x) - p.x) < 9.0 and (r.p as Vector2).distance_to(p) < wide + float(r.s) * 0.6 and not SeaRocks.cleared.has(int(r.id)):
			return false
	for i in 9:
		var q := p + (Vector2.from_angle(TAU * i / 8.0) * wide if i < 8 else Vector2.ZERO)
		if height(q.x, q.y) > -float(NetThrow.cfg.boat.deep) or in_sea_block(q):
			return false
	return true


## The hours of a fishing boat's day (trades.json boats.sail, moved to the hours the catch aboard is counted by).
func fish_hours() -> Dictionary:
	var S: Dictionary = Trades.cfg.boats.sail
	if Play.on and LiveFish.on():                             # L2: out at dawn, home between noon and half past two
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


var _sailed_at := -1.0                      # H1: the game's clock when the boats last moved


## Move every fishing boat to where it is at this time of day (C1; BoatRoutes has the rule).
func _sail_boats() -> void:
	var S := fish_hours()
	if not bool(S.on) or flag("--nosail"):
		return
	var phase := day_phase()
	var secs := Coin.clock
	var real := 0.0 if secs == _sailed_at else get_process_delta_time()   # H1: the crew rows in real seconds, and stops while the game is paused
	_sailed_at = secs
	var S0 := S
	if not NetShow.open.is_valid():                           # H2: where a round net can be thrown
		NetThrow.ready()
		NetShow.open = net_room
	var own := FishingDay.on()                                 # H1: each boat its own hours, home when its fish lands
	fishing_day().look()
	for boat in boats_node.get_children():
		if not boat.has_meta("sails") or not bool(boat.get_meta("sails")):
			continue
		S = boat_hours(boat, S0)
		if S.is_empty():                                        # (no time for a trip today)
			S = S0.duplicate()
			S.merge({"out_from": 2.0, "out_to": 2.0, "back_from": 2.0, "back_to": 2.0}, true)
		var t0: Transform3D = boat.get_meta("t0")
		var yaw0 := t0.basis.get_euler().y
		var ph := phase
		if boat.has_meta("night"):                              # F4: out from dusk to dawn, the lamp lit
			ph = Trades.night_phase(phase, S) if not own else phase
			var lit := Trades.lampara_lit(phase)
			for nm in ["LamparaGlow", "LamparaLight", "LamparaHalo"]:
				var n := boat.get_node_or_null(nm)
				if n != null:
					n.visible = lit
		if own and phase + 1.0 < float(S.back_to) + 0.01:       # H1: a trip that began last evening
			ph = phase + 1.0
		if boat.has_meta("ramp"):                               # R9: down the ramp in the morning, hauled back up in the afternoon
			var rp := BoatRoutes.ramp(ph if own else phase, S)
			if float(rp.u) < 1.0 and not (boat.has_meta("crew") and (boat.get_meta("crew") as GozzoNew).behind()):
				_pose_ramp_boat(boat, float(rp.u))
				if boat.has_meta("crew"):
					(boat.get_meta("crew") as GozzoNew).sail("moored" if float(rp.u) <= 0.0 or own else "slide", boat.get_meta("home"), yaw0, boat.get_meta("home"), real)
				continue
			if float(boat.get_meta("ramp_u", 0.0)) < 1.0:
				boat.set_meta("ramp_u", 1.0)
				if dry_boat.is_valid():
					dry_boat.call(boat, 0.0)
			ph = float(rp.phase)
		var spot: Vector2 = S.get("spot", boat.get_meta("spot"))
		var course: PackedVector2Array = S.get("way", boat.get_meta("way", PackedVector2Array()))
		if course.size() < 2:
			course = PackedVector2Array([boat.get_meta("home"), spot])
		course = boat_ways().way(BoatWays.key_of(boat), "out" if ph < float(S.back_from) else "back", course)   # E3
		var w := BoatRoutes.at(ph, boat.get_meta("home"), yaw0, spot, S, secs, course, float(boat.get_meta("first", 0.0)))
		if str(w.state) == "moored" and boat.has_meta("crew") and (boat.get_meta("crew") as GozzoNew).behind():
			w["state"] = "back"                                  # H2: it had to wait for its net and is not home yet
		var rope := boat.get_node_or_null("MooringLine")       # M1: cast off while it is out
		if rope != null:
			rope.visible = str(w.state) == "moored"
		var t := Transform3D(Basis(Vector3.UP, float(w.yaw) - yaw0) * t0.basis, Vector3((w.at as Vector2).x, t0.origin.y, (w.at as Vector2).y))
		if boat.has_meta("crew"):                               # H1: the man rows it; it runs on a little after each pull
			var crew: GozzoNew = boat.get_meta("crew")
			var st := "turn" if bool(w.get("turning", false)) else str(w.state)
			var ends := float(S.back_from)                         # H2: how long until it has to leave its ground (or is there)
			if S.has("gather"):
				ends -= float(S.turn) * (1.0 - float(NetThrow.cfg.boat.over_turn))
			if S.has("gather") and st == "turn" and ph < ends and crew.behind_or_busy():
				st = "fishing"                                  # he still lays his net away: the boat comes round a little later
			t.origin += t.basis.z * crew.sail(st, w.at, float(w.yaw), boat.get_meta("home"), real, crew.time_left(ph, float(S.out_to) if st == "out" else ends, real, phase, st == "out", ends - float(S.out_to)))
			if crew.net != null and str(w.state) != "moored":     # H2: it lies still while he throws his net, and waits until the net is in
				t = crew.net.place(t, st, real)
		if move_boat.is_valid():
			move_boat.call(boat, t)
		else:
			boat.transform = t


func stages_on() -> bool:
	return Play.on and bool(Play.cfg.building.on) and not flag("--nostages")


## Start a building site on this house's plot (C1): the finished house is hidden until it is done.
func _start_site(h: Dictionary, key: String, t := 0.0) -> Dictionary:
	var Bc: Dictionary = Play.cfg.building
	var poly: Array = h.poly
	var y0: float = float(h.get("floor_y", 0.0)) if hill else 0.0
	var top := float(h.floors) * float(Bc.floor_height)
	var mid := Vector2.ZERO
	for q in poly:
		mid += q / float(poly.size())
	var wallc := Color(Bc.wall[0], Bc.wall[1], Bc.wall[2])
	var footc := Color(Bc.footing_colour[0], Bc.footing_colour[1], Bc.footing_colour[2])
	var polec := Color(Bc.pole[0], Bc.pole[1], Bc.pole[2])
	var root := Node3D.new()
	root.name = "Site"
	sites_node.add_child(root)
	var mf := MeshBuilder.new()
	var mw := MeshBuilder.new()
	var mp := MeshBuilder.new()
	var mr := MeshBuilder.new()
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		var d := (b - a).normalized()
		var n := Vector2(d.y, -d.x)
		if n.dot((a + b) * 0.5 - mid) < 0.0:
			n = -n
		var bas := Basis(Vector3.UP, atan2(-d.y, d.x))
		mf.box("stone", _v3((a + b) * 0.5, y0 - 0.6), Vector3(a.distance_to(b) + 0.5, 1.8, 0.55), bas, footc)
		var n3 := Vector3(n.x, 0, n.y)                          # bare walls, one metre high: the node is stretched as they rise
		mw.box("stone", _v3((a + b) * 0.5, 0.5), Vector3(a.distance_to(b) + 0.36, 1.0, 0.36), bas, wallc)
		var pa := a + (n - d) * 0.7                            # scaffolding: a pole at each corner, planks every two metres up
		mp.box("wood", _v3(pa, y0 + (top + 1.0) * 0.5 - 0.4), Vector3(0.12, top + 1.8, 0.12), Basis.IDENTITY, polec)
		var lift := 2.0
		while lift < top + 0.5:
			mp.box("wood", _v3((a + b) * 0.5 + n * 0.7, y0 + lift), Vector3(a.distance_to(b) + 1.4, 0.06, 0.5), bas, polec.lightened(0.15))
			lift += 2.0
		if n3 == Vector3.ZERO:
			continue
	if poly.size() == 4:                                      # roof timbers across the top
		var across := maxi(2, int((poly[0] as Vector2).distance_to(poly[1]) / 0.9))
		for k in across + 1:
			var p: Vector2 = (poly[0] as Vector2).lerp(poly[1], float(k) / across)
			var q2: Vector2 = (poly[3] as Vector2).lerp(poly[2], float(k) / across)
			var dd := (q2 - p).normalized()
			mr.box("wood", _v3((p + q2) * 0.5, y0 + top + 0.1), Vector3(p.distance_to(q2) + 0.4, 0.16, 0.12), Basis(Vector3.UP, atan2(-dd.y, dd.x)), polec.darkened(0.1))
	var parts := []
	if bool(Bc.get("kit", true)):                             # F4: the Blender-made site pieces instead of the boxes above
		parts = _kit_site(root, poly, mid, y0, top, h)
		if StoneRun.on("level1") and house_bare(h) and not h.has("cottage"):   # H1: the wall going up is the wall it will have
			Look.level1_site(parts[1], look_stone(h), int(h.get("seed", 0)), float(h.get("floor_y", y0)), y0 + top)
	else:
		for m in [mf, mw, mp, mr]:
			var mi := MeshInstance3D.new()
			mi.mesh = m.commit(mats)
			root.add_child(mi)
			parts.append(mi)
		(parts[1] as Node3D).position.y = y0
	var site := {"id": house_id(h), "key": key, "t": t, "top": top, "root": root, "walls": parts[1], "poles": parts[2], "rafters": parts[3]}
	if parts.size() > 4:
		site["courses"] = parts[4]
		site["lifts"] = parts[5]
		site["wall_tops"] = parts[6]
		site["y0"] = y0
	sites.append(site)
	_show_site(site)
	return site


## One run of a site-kit piece (each is 2.4 m long from its pivot along +X) from `a` to `b` at
## height `y`, outer face towards `n`; the last piece is squeezed to fit.
func _kit_run(parent: Node3D, id: String, a: Vector2, b: Vector2, n: Vector2, y: float, variant := "") -> void:
	var d := (b - a).normalized()
	if Vector2(-d.y, d.x).dot(n) < 0.0:                       # walk the other way so the piece's +Z is the outside
		var sw := a
		a = b
		b = sw
		d = -d
	var length := a.distance_to(b)
	var count := maxi(1, int(ceil(length / 2.4 - 0.05)))
	for k in count:
		var from := a + d * 2.4 * k
		var piece := PropKit.add(parent, id, Vector3(from.x, y, from.y), rad_to_deg(atan2(-d.y, d.x)), variant)
		if piece and k == count - 1:
			piece.scale = Vector3(clampf((length - 2.4 * k) / 2.4, 0.05, 1.0), 1.0, 1.0)


## The building site of one house from the Blender-made kit (F4; tools/kit/props/BUILDINGS.md):
## a stone footing, wall courses a metre high that appear one by one, scaffolding on the two
## longest walls, a ladder, roof timbers, and a few props by the front. Returns the parts in
## the order _start_site keeps them: [footing, walls, poles, rafters, courses, lifts, wall tops].
func _kit_site(root: Node3D, poly: Array, mid: Vector2, y0: float, top: float, h: Dictionary) -> Array:
	PropKit.ready()
	var foot := Node3D.new()
	var walls := Node3D.new()
	var poles := Node3D.new()
	var rafters := Node3D.new()
	for nd in [foot, walls, poles, rafters]:
		root.add_child(nd)
	var edges := []
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		var d := (b - a).normalized()
		var n := Vector2(d.y, -d.x)
		if n.dot((a + b) * 0.5 - mid) < 0.0:
			n = -n
		edges.append({"a": a - n * 0.22, "b": b - n * 0.22, "n": n, "len": a.distance_to(b)})   # the wall's centre line, just inside the plot's edge
	for e in edges:
		_kit_run(foot, "site_footing", e.a, e.b, e.n, y0)
	var n_courses := maxi(1, int(ceil(top - 0.5)))
	var courses := []
	var tops := Node3D.new()
	walls.add_child(tops)
	for k in n_courses:
		var course := Node3D.new()
		walls.add_child(course)
		for e in edges:
			if k % 2 == 0:
				_kit_run(course, "site_wall", e.a, e.b, e.n, y0 + 0.5 + k)
			else:
				_kit_run(course, "site_wall", e.b, e.a, -e.n, y0 + 0.5 + k)   # alternate courses run the other way, so the same stones do not line up
		courses.append(course)
	for e in edges:
		_kit_run(tops, "site_wall_top", e.a, e.b, e.n, 0.0)
	tops.position.y = y0 + 0.5
	var by_len := edges.duplicate()
	by_len.sort_custom(func(p, q): return float(p.len) > float(q.len))
	var lifts := []
	var lift := 0.0
	while lift < top - 0.6:
		var ln := Node3D.new()
		poles.add_child(ln)
		for e in by_len.slice(0, 2):
			if float(e.len) < 2.4:
				continue
			var fa: Vector2 = (e.a as Vector2) + (e.n as Vector2) * 0.22
			var fb: Vector2 = (e.b as Vector2) + (e.n as Vector2) * 0.22
			var dd := (fb - fa).normalized()
			if Vector2(-dd.y, dd.x).dot(e.n) < 0.0:
				var sw := fa
				fa = fb
				fb = sw
				dd = -dd
			var bays := maxi(1, int(floor(float(e.len) / 2.4)))
			var start := fa + dd * (float(e.len) - bays * 2.4) * 0.5
			for k in bays:
				PropKit.add(ln, "site_scaffold", Vector3(start.x + dd.x * 2.4 * k, y0 + lift, start.y + dd.y * 2.4 * k), rad_to_deg(atan2(-dd.y, dd.x)), "Bay")
			PropKit.add(ln, "site_scaffold", Vector3(start.x + dd.x * 2.4 * (bays - 1), y0 + lift, start.y + dd.y * 2.4 * (bays - 1)), rad_to_deg(atan2(-dd.y, dd.x)), "End")
		lifts.append(ln)
		lift += 2.0
	if not by_len.is_empty():                                 # a ladder against the third-longest wall (or the longest, on a small plot)
		var e: Dictionary = by_len[mini(2, by_len.size() - 1)]
		var at: Vector2 = ((e.a as Vector2) + (e.b as Vector2)) * 0.5 + (e.n as Vector2) * 0.24
		PropKit.add(poles, "site_ladder", Vector3(at.x, y0, at.y), rad_to_deg(atan2((e.n as Vector2).x, (e.n as Vector2).y)))
	if poly.size() == 4:                                      # roof timbers across the top, along the first wall
		var p0: Vector2 = ((poly[0] as Vector2) + (poly[3] as Vector2)) * 0.5
		var p1: Vector2 = ((poly[1] as Vector2) + (poly[2] as Vector2)) * 0.5
		var span := ((poly[0] as Vector2).distance_to(poly[3]) + (poly[1] as Vector2).distance_to(poly[2])) * 0.5
		var dr := (p1 - p0).normalized()
		var count := maxi(1, int(ceil(p0.distance_to(p1) / 2.4 - 0.05)))
		for k in count:
			var from := p0 + dr * 2.4 * k
			var piece := PropKit.add(rafters, "site_rafters", Vector3(from.x, y0 + 0.5 + n_courses + 0.38, from.y), rad_to_deg(atan2(-dr.y, dr.x)))
			if piece:
				piece.scale = Vector3(clampf((p0.distance_to(p1) - 2.4 * k) / 2.4, 0.05, 1.0) if k == count - 1 else 1.0, span / 6.0, span / 6.0)
	var front: Dictionary = by_len[0] if not by_len.is_empty() else {}
	if not front.is_empty():                                  # what the builders left by the longest wall
		var kinds := ["StoneStack", "MortarTub", "TimberStack", "SandHeap", "Wheelbarrow", "TilePile"]
		var seed := int(absf((h.m as Vector2).x * 13.0 + (h.m as Vector2).y * 7.0))
		for k in 2:
			var along := 0.25 + 0.5 * k
			var at2: Vector2 = (front.a as Vector2).lerp(front.b, along) + (front.n as Vector2) * 1.9
			PropKit.add(foot, "site_props", Vector3(at2.x, (height(at2.x, at2.y) if hill else 0.0), at2.y), float((seed * (k + 3)) % 360), kinds[(seed + k * 2) % kinds.size()])
	return [foot, walls, poles, rafters, courses, lifts, tops]


func _site_for(id: String):
	for s in sites:
		if s.id == id:
			return s
	return null


func _show_site(s: Dictionary) -> void:
	var Bc: Dictionary = Play.cfg.building
	var f := float(s.t) / maxf(0.1, float(Bc.seconds))
	(s.walls as Node3D).visible = f > float(Bc.footing)
	(s.poles as Node3D).visible = f > float(Bc.footing)
	if s.has("courses"):                                      # F4: the kit's walls rise a course (one metre) at a time
		var up := float(s.top) * clampf((f - float(Bc.footing)) / (float(Bc.walls) - float(Bc.footing)), 0.0, 1.0)
		var shown := 0
		for k in (s.courses as Array).size():
			(s.courses[k] as Node3D).visible = float(k) < up
			shown += 1 if float(k) < up else 0
		(s.wall_tops as Node3D).position.y = float(s.y0) + 0.5 + shown
		(s.wall_tops as Node3D).visible = shown > 0 and f <= float(Bc.walls)
		for k in (s.lifts as Array).size():
			(s.lifts[k] as Node3D).visible = up + 1.5 > 2.0 * k
		(s.rafters as Node3D).visible = f > float(Bc.walls)
		return
	(s.walls as Node3D).scale.y = maxf(0.05, float(s.top) * clampf((f - float(Bc.footing)) / (float(Bc.walls) - float(Bc.footing)), 0.0, 1.0))
	(s.rafters as Node3D).visible = f > float(Bc.walls)


## The building sites move on; a finished one gives way to its house (C1).
var picture_changed := Callable()        # v1.273: set by main.gd: the Menu's Picture choice was changed
var layers_btn: Button
var layer_test: LayerTest
var frame_label: Label  # K6: frames a second, for the player to read on their own machine (Test tools)
var _frame_age := 0.0
var _frame_n := 0

## Switch the frame time readout on or off; true if it is now on.
func show_frame_time() -> bool:
	if frame_label == null:
		var ft_layer := CanvasLayer.new()
		ft_layer.layer = 50
		add_child(ft_layer)
		frame_label = Label.new()
		frame_label.position = Vector2(8, 60)
		frame_label.add_theme_color_override("font_color", Color(1, 1, 0.6))
		frame_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		frame_label.add_theme_constant_override("outline_size", 4)
		frame_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame_label.visible = false
		ft_layer.add_child(frame_label)
	frame_label.visible = not frame_label.visible
	return frame_label.visible


func _frame_time(delta: float) -> void:
	if frame_label == null or not frame_label.visible:
		return
	_frame_age += delta
	_frame_n += 1
	if _frame_age >= 0.5:
		var info := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		frame_label.position = Vector2(10, get_viewport().get_visible_rect().size.y - 34)
		frame_label.text = "%d frames a second · %.1f ms a frame · %d things drawn" % [roundi(_frame_n / _frame_age), 1000.0 * _frame_age / _frame_n, info]
		_frame_age = 0.0
		_frame_n = 0


var _carry := {}        # K6: each town's carrying speed, kept for half a second
var _carry_age := 0.0

func _build_sites(delta: float) -> void:
	_carry_age += delta
	if _carry_age > 0.5:
		_carry_age = 0.0
		_carry.clear()
	for i in range(sites.size() - 1, -1, -1):
		var s: Dictionary = sites[i]
		var tid := int(house_town.get(s.id, 0))                 # G7: families with no job carry the materials; fewer hands, slower building
		if not _carry.has(tid):                                 # K6: counted once per town, twice a second, not per site per frame
			_carry[tid] = 1.0
			if Towns.on and not Play.home_cost(Play.families(tid) - 1).is_empty():
				_carry[tid] = site_carry_speed(tid)
		var carry := float(_carry[tid])
		s.t = float(s.t) + delta * float(Play.cfg.arrivals.speeds.get(Growth.speed, 1.0)) * carry
		if float(s.t) >= float(Play.cfg.building.seconds) or not stages_on() or flag("--sitesdone"):   # --sitesdone: for pictures
			(s.root as Node).queue_free()
			if house_nodes.has(s.key):
				(house_nodes[s.key] as Node3D).visible = true
			sites.remove_at(i)
		else:
			_show_site(s)
			if house_nodes.has(s.key):
				(house_nodes[s.key] as Node3D).visible = false


## For pictures (--stagedemo): the three newest houses shown part built, at three stages.
func stage_demo() -> void:
	var last := []
	for h in plots.houses:
		if h.kind != "annex" and house_nodes.has(h.key):
			last.append(h)
	var marks := [0.1, 0.5, 0.9]
	for k in mini(3, last.size()):
		var h: Dictionary = last[last.size() - 1 - k]
		_start_site(h, h.key, float(marks[k]) * float(Play.cfg.building.seconds))
		(house_nodes[h.key] as Node3D).visible = false


## A name for a house that stays the same while the town grows: where it stands.
static func house_id(h: Dictionary) -> String:
	if h.has("pid"):                                           # R1: a stored plot's own id
		return str(h.pid)
	return "%.1f,%.1f" % [(h.m as Vector2).x, (h.m as Vector2).y]


## A2 (v1.184): does this town sell from the maker's door? Only while it is at the lowest town level.
func sells_direct(tid: int) -> bool:
	Trades.ready()
	var D: Dictionary = Trades.cfg.get("direct", {})
	return bool(D.get("on", false)) and Towns.on and Play.on and int(Towns.book(tid).get("level", 1)) <= int(D.get("level", 1))


## One turn of the households (v1.54, only with "Households: on"): families with every need
## met move up a level, and each house takes the look of its families' average wealth.
## The input of a town's day of trades (Trades.work), built in one place so the night's work (T8) and the day's
## own are made from exactly the same thing.
func _trade_input(tid: int, town: Dictionary, svs: Array) -> Dictionary:
	return {"lanes": town.lanes, "piazzas": town.piazzas, "walk_key": town.walk_key, "houses": town.houses.filter(func(h): return int(h.get("town", 0)) == tid), "services": svs, "stock": Towns.book(tid).stock if Towns.on else {}, "yields": Towns.yields(tid) if Towns.on else {}, "brought": Towns.book(tid).get("brought", {}) if Towns.on else {}, "kept_in": Keeping.carried(Towns.book(tid)) if Towns.on and Play.on else {}, "brought_store": Towns.book(tid).get("brought_store", {}) if Towns.on else {},
		"limits": Limits.of(Towns.book(tid)).limits if Towns.on else {}, "reserves": Limits.of(Towns.book(tid)).reserves if Towns.on else {}, "caps": Market.of(Towns.book(tid)) if Towns.on else {}, "caps_at": Market.at_all(Towns.book(tid)) if Towns.on else {}, "direct": sells_direct(tid), "live": {"fish": true} if Play.on and LiveFish.on() else {}}.merged(carry_for(tid, svs)).merged({"hulls": hulls_for_fishing(tid)} if Boatyard.on and Towns.on and Play.on else {}).merged({"set_aside": Works.wants(Towns.book(tid).stock, Towns.book(tid).get("kept", []), Limits.of(Towns.book(tid)).limits, Limits.of(Towns.book(tid)).reserves)} if Towns.on and Play.on else {})


## All that a town's trades are worked out from, as one number (the walking map by the number it is known by).
func _trade_sig(w_in: Dictionary) -> int:
	var c := w_in.duplicate()
	c.erase("lanes")
	c.erase("piazzas")
	return var_to_str(c).hash()


var _night_trade := {}                       # T8: town id -> {"sig", "w"}: its trades worked out during the night
var night_hits := 0                          # T8: sunrises that used the night's work (for the tests)
var night_runs := 0


## T8 (time.json spread_night): during the night, one town a frame, work out each town's trades ahead, as the sunrise
## will. At sunrise they are used only if what they were made from is exactly the same (else worked out again), so the
## game plays the same to the last coin and crate.
func night_pump() -> void:
	if not Households.on or not Play.on or not bool(NewTime.cfg.get("spread_night", {}).get("on", false)):
		return
	var h := day_hour()
	var night_from := float(Coin.cfg.day.dusk_hour)
	if h < night_from and h >= float(Coin.cfg.day.dawn_hour):
		_night_trade = {}                                    # by day: nothing kept
		return
	for tid in (Towns.ids() if Towns.on else [0]):
		if _night_trade.has(tid):
			continue
		var town := households_town()
		var svs := []
		for si in town.services.size():
			if int(town.services[si].get("town", 0)) == tid:
				svs.append(town.services[si])
		var w_in := _trade_input(tid, town, svs)
		var parts := {}
		if OS.get_cmdline_user_args().has("--spreadwhy"):
			for k in w_in:
				parts[k] = var_to_str(w_in[k]).hash()
		_night_trade[tid] = {"sig": _trade_sig(w_in), "w": Trades.work(w_in, households), "parts": parts}
		night_runs += 1
		return                                               # one town a frame


func _households_turn() -> void:
	if not Households.on:
		hh = {}
		_households_panel()
		return
	var _t3 := Time.get_ticks_usec()
	var T3 := {}
	var town := households_town()
	T3["town data"] = Time.get_ticks_usec() - _t3
	trade = {}
	trade_by = {}
	if Play.on:                                               # fish reaches only those the trades supply (v1.59)
		var parts := []                                        # F1: each town works its own day, with its own houses, stalls and stores
		_stock_fed = {}
		var ids := Towns.ids() if Towns.on else [0]
		for tid in ids:
			var idx := []
			var svs := []
			for si in town.services.size():
				if int(town.services[si].get("town", 0)) == tid:
					idx.append(si)
					svs.append(town.services[si])
			var _tw := Time.get_ticks_usec()
			var w_in := _trade_input(tid, town, svs)
			var w: Dictionary = {}
			var pre: Dictionary = _night_trade.get(tid, {})
			if not pre.is_empty() and int(pre.sig) == _trade_sig(w_in):   # T8: worked out during the night, and nothing it reads has changed
				w = (pre.w as Dictionary).duplicate(true)
				night_hits += 1
			else:
				if not pre.is_empty() and OS.get_cmdline_user_args().has("--spreadwhy"):
					var diff := []
					for k in w_in:
						if var_to_str(w_in[k]).hash() != int(pre.parts.get(k, 0)):
							diff.append(k)
					print("T8: night work not used for town %d: changed %s" % [tid, str(diff)])
				w = Trades.work(w_in, households)
			_night_trade.erase(tid)
			T3["trades town %d" % tid] = Time.get_ticks_usec() - _tw
			if Play.on and LiveFish.on():                          # L2: fish is live; the other foods stay on the daily sum
				_live_join(tid, w)
			var b := Towns.book(tid)
			_stock_fed[tid] = 0
			if int(b.food) > 0:                                    # T2: a new town's families eat what they brought
				for h in town.houses:
					if int(h.get("town", 0)) != tid:
						continue
					for f in int(h.get("home_floors", 1)):
						var fk := "%s/%d" % [h.id, f]
						if not w.supplied.food.has(fk) and int(_stock_fed[tid]) < int(b.food):
							w.supplied.food[fk] = "the food they brought"
							_stock_fed[tid] = int(_stock_fed[tid]) + 1
			trade_by[tid] = w
			parts.append([w, idx])
		trade = Trades.merge(parts)
		town["supply"] = {"food": trade.fed}
		if wood_rules():                                       # fuel comes from woodcutters through the wood store (A1)
			town["supply"]["fuel"] = trade.supplied.get("fuel", {})
		for need in trade.supplied:                            # G3 on: every other need a good meets (wine at the osteria)
			if need != "food" and need != "fuel":
				town["supply"][need] = trade.supplied[need]
		var kinds := {}                                        # G7: how many kinds of food each family had today
		for g in trade.get("had", {}):
			if str(Trades.cfg.goods[g].get("need", "")) == "food":
				for fk in trade.had[g]:
					kinds[fk] = int(kinds.get(fk, 0)) + 1
		for fk in trade.fed:                                   # food the settlers brought is one kind
			if not kinds.has(fk):
				kinds[fk] = 1
		for want in [2, 3]:
			var got := {}
			if NewTime.all_live() and LiveFish.on():             # T6: kinds eaten over the family's last `want` sunrises (one crate a sunrise)
				for ltid in LiveFish.towns:
					var logs: Dictionary = LiveFish.towns[ltid].get("ate_log", {})
					for fk in logs:
						var lg: Array = logs[fk]
						var u := {}
						for i in range(maxi(0, lg.size() - want), lg.size()):
							u[lg[i]] = true
						if u.size() >= want:
							got[fk] = "%d kinds of food over its last %d weeks" % [u.size(), want]
			else:
				for fk in kinds:
					if int(kinds[fk]) >= want:
						got[fk] = "%d kinds of food" % int(kinds[fk])
			town["supply"]["food%d" % want] = got
		town["supply"]["delicacy"] = Households.delicacy(trade.get("had", {}))   # H1: shellfish or salted fish
		if Towns.on and bool(Towns.cfg.town_levels.on):
			town["town_levels"] = {}                             # H1: the piazza need looks at the town's level
			for tid2 in Towns.ids():
				town.town_levels[tid2] = int(Towns.book(tid2).get("level", 1))
		households.pay_upgrade = _pay_upgrade
	T3["before needs"] = Time.get_ticks_usec() - _t3
	if Play.on and BuildingWorks.on() and Households.ladder() and SaveGame.pending.is_empty():
		for wid in BuildingWorks.list.keys():
			if int(BuildingWorks.list[wid].level) <= households.house_level_of(str(wid)):
				works_call_off(str(wid))                            # v1.275: loading used to pay again for a level the house already had: paid back
			elif BuildingWorks.done(str(wid)):                    # paid for and built: the house moves up, even if a need has gone short since
				households.house_levels[str(wid)] = maxi(households.house_level_of(str(wid)), mini(int(BuildingWorks.list[wid].level), Households.top_level()))
				_works_done[str(wid)] = true
	Upgrades.begin()                                         # M6: who is ready is worked out afresh
	var fams := households.step(town)
	Upgrades.end()
	T3["needs (step)"] = Time.get_ticks_usec() - _t3
	_works_after()                                           # U1: the finished works' scaffolding comes down
	last_fams = fams
	fams_by = {}
	town_sum = {}
	for fam in fams:
		var ft := int(house_town.get(fam.house, 0))
		fam["town"] = ft
		if not fams_by.has(ft):
			fams_by[ft] = []
		fams_by[ft].append(fam)
	for tid in Towns.ids(false):
		town_sum[tid] = Households.summary(fams_by.get(tid, []))
		if Play.on:                                            # G6: each town's own approval
			approval_by[tid] = Approval.score(approval_facts(tid))
			Towns.book(tid)["approval"] = int(approval_by[tid].score)
	if Play.on:                                               # G8: a town's level, from its families and buildings
		for tid in Towns.ids():
			var lv_was := int(Towns.book(tid).get("level", 1))
			if Towns.raise(Towns.book(tid), town_counts(tid), town_kinds(tid)) > 0:
				var lux_used := Origins.take_of(Towns.book(tid), str(Origins.cfg.get("luxury", {}).get("origin", "")), Towns.level_portoro(lv_was, int(Towns.book(tid).level)))   # X2: the Portoro goes into the fountain
				if lux_used > 0:
					Towns.book(tid).stock["stone"] = int(Towns.book(tid).stock.get("stone", 0)) - lux_used
					Records.note(tid, "stone", "building", lux_used)
					level_log.append("%s set %d pieces of Portoro into its fountain" % [str(Towns.book(tid).name), lux_used])
				level_log.append("%s reached level %d (%s) with %s; the well's look goes to %d" % [str(Towns.book(tid).name), int(Towns.book(tid).level), Towns.level_name(int(Towns.book(tid).level)), str(town_counts(tid)), int(Towns.book(tid).level)])
				note = "%s is now a %s (town level %d). It has a development point to spend: click its well." % [str(Towns.book(tid).name) if str(Towns.book(tid).name) != "" else "The town", Towns.level_name(int(Towns.book(tid).level)), int(Towns.book(tid).level)]
				if game_ui:
					game_ui.toast(note)
	if _well_looks() != well_looks:                           # a town grew into its next well (W1)
		services_changed.call_deferred()
	if Play.on:                                               # goals (v1.60); each town has its own list (F1)
		for tid in Towns.ids():
			var reached := Coin.check_goals(fams_by.get(tid, []), tid)
			if not reached.is_empty():
				note = "Goal reached%s: %s" % [(" in " + str(Towns.book(tid).name)) if Towns.ids().size() > 1 else "", reached[-1]]
				if game_ui:
					game_ui.toast(note)
	fam_by_house = {}
	for fam in fams:
		if not fam_by_house.has(fam.house):
			fam_by_house[fam.house] = []
		fam_by_house[fam.house].append(fam)
	hh = Households.summary(fams)
	var look: Dictionary = Households.cfg.shows.look
	for h in plots.houses:
		var own: Dictionary = plots.houses[h.owner] if h.kind == "annex" and h.has("owner") else h
		var id := house_id(own)
		if hh.house_wealth.has(id):
			h["wealth"] = look[Households.band_of(hh.house_wealth[id])] if bool(Households.cfg.shows.get("wealth_on", true)) else "middle"   # M5: the switch
			if bool(Households.cfg.shows.get("wealth_on", true)) and int(hh.house_level.get(id, 1)) >= int(Households.cfg.shows.get("grand_from", 99)):
				h["wealth"] = "rich"                               # H1: a level 5 house keeps its rich face (its reward)
	T3["after needs"] = Time.get_ticks_usec() - _t3
	_draw_ready_marks()                                      # M6
	if flag("--wealthdemo"):                                # M5, for pictures: poor, middle, rich, house after house
		var wi := 0
		for h in plots.houses:
			if h.kind != "annex":
				h["wealth"] = ["poor", "middle", "rich"][wi % 3]
				wi += 1
	_households_panel()
	T3["panel"] = Time.get_ticks_usec() - _t3
	if OS.get_cmdline_user_args().has("--f3time"):
		var o := PackedStringArray()
		for k in T3:
			o.append("%s %.0f" % [k, T3[k] / 1000.0])
		print("Families' day (ms, running): " + ", ".join(o))


## G8: what a town's level is counted from: its families, and those at house level 2 and 3 or more.
func town_counts(tid: int) -> Dictionary:
	var out := {"families": 0, "l2": 0, "l3": 0, "l4": 0, "l5": 0}
	out["portoro"] = Origins.luxury_held(Towns.book(tid))      # X2
	for s in services:                                        # L2: the town's piazza: its size, and how much of its edge is built on
		if Towns.is_well(str(s.kind)) and not s.has("site") and int(s.get("town", 0)) == tid:
			var pts := []
			for h in plots.houses:
				pts.append(h.m)
			for o in services:
				if not Towns.is_stall(str(o.kind)) and not Towns.has_piazza(str(o.kind)) and not o.has("site"):
					pts.append(o.at)
			out["piazza_area"] = Towns.area_of(Towns.radius_at(s.at))
			out["piazza_main"] = int(out.piazza_area)
			out["piazza_front"] = Towns.fronted(s.at, Towns.radius_at(s.at), pts)
	if out.has("piazza_main"):                                # B3 (v1.189): the town's piazzettas count too: the total, not the largest
		var extra := []
		for s in services:
			if Towns.is_piazzetta(str(s.kind)) and not s.has("site") and int(s.get("town", 0)) == tid:
				extra.append(float(s.get("piazza_area", 0.0)))
			elif Towns.is_second(str(s.kind)) and int(s.get("town", 0)) == tid:   # B4: a second well's piazza counts too
				extra.append(float(Towns.area_of(Towns.radius_at(s.at))))
				out["second_wells"] = int(out.get("second_wells", 0)) + 1
		var T := Towns.piazza_total(int(out.piazza_main), extra)
		out["piazza_area"] = int(T.total)
		out["piazzettas"] = int(T.n)
		out["piazzetta_area"] = int(T.extra)
	var top := {}                                             # overnight 2: each house's level (its top family's)
	for fam in fams_by.get(tid, []):
		out.families += 1
		top[fam.house] = maxi(int(top.get(fam.house, 1)), int(fam.level))
	var by_houses: bool = bool(Towns.cfg.town_levels.get("count_houses", false))
	for fam in fams_by.get(tid, []):                          # before: families at each house level or more
		if by_houses:
			break
		for k in [2, 3, 4, 5]:
			if int(fam.level) >= k:
				out["l%d" % k] = int(out["l%d" % k]) + 1
	if by_houses:                                             # now (Adam): houses at each level or more, as Manor Lords counts burgage plots
		for id in top:
			for k in [2, 3, 4, 5]:
				if int(top[id]) >= k:
					out["l%d" % k] = int(out["l%d" % k]) + 1
	return out


## G8: a town spends a development point on a perk. "" or why not.
func take_perk(tid: int, id: String) -> String:
	var why := Towns.take_perk(Towns.book(tid), id)
	if why == "":
		_save_services()
		refresh(false)
		if game_ui:
			game_ui.toast("%s now has %s: %s" % [str(Towns.book(tid).name), str(Towns.perk(id).name), str(Towns.perk(id).text)])
	return why


## G8: the kinds of building standing in a town: {kind: true}.
func town_kinds(tid: int) -> Dictionary:
	var out := {}
	for s in services:
		if int(s.get("town", 0)) == tid and not s.has("site"):
			out[str(s.kind)] = true
	return out


## The look of each town's well: its town level (G8), or by its families where levels are off
## or the game rules are (F1): {place in services: 1 to 5}.
func _well_looks() -> Dictionary:
	Towns.ready()
	if Play.on and bool(Towns.cfg.town_levels.on) and Towns.look <= 0:
		var by_level := {}
		for i in Towns.wells(services):
			by_level[i] = clampi(int(Towns.book(int(services[i].get("town", 0))).get("level", 1)), 1, (Towns.cfg.levels as Array).size())
		return by_level
	var counts := {}
	for tid in fams_by:
		counts[tid] = (fams_by[tid] as Array).size()
	return Towns.looks_by(services, counts)


## The small panel: families, levels, bands, needs met.
func _households_panel() -> void:
	if hh_panel == null:
		return
	hh_panel.get_parent().visible = Households.on and not Play.on    # in the game the top bar shows this (U1)
	if game_ui:
		game_ui.update.call_deferred()
	if hh.is_empty() or (Play.on and int(hh.get("families", 0)) == 0):
		if Play.on:
			hh_panel.text = coin_lines() + "\n\nHouseholds\nNo families yet.\n\n" + arrivals_line()
		return
	var t := (coin_lines() + "\n\n" if Play.on else "") + "Households\n%d families in %d houses" % [hh.families, hh.houses]
	var lv := PackedStringArray()
	for l in hh.levels:
		lv.append("level %d: %d" % [l, hh.levels[l]])
	t += "\n" + ", ".join(lv)
	t += "\npoor %d, getting by %d, prosperous %d" % [hh.bands.poor, hh.bands.getting_by, hh.bands.prosperous]
	t += "\nneeds met on average: %d%%" % int(round(hh.wealth * 100.0))
	for need in hh.needs:
		t += "\n  %s: %d of %d" % [need, hh.needs[need][0], hh.needs[need][1]]
	if Play.on:
		t += "\n" + fish_lines()
		t += "\n\n" + arrivals_line()
	elif Growth.on:
		t += "\n" + ("Families are arriving." if Households.family_arrives(Growth.settled, hh.wealth) else "Nobody new comes: under %d%% of needs are met." % int(round(float(Households.cfg.shows.arrive_wealth) * 100.0)))
	hh_panel.text = t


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
	if not dry:
		FreezeLog.cause("a building placed")
	var clicked := at
	var turn := place_turn if can_turn(kind) else 0            # issue 14: R / T turn a whole building a quarter at a time
	# R8: the facing place_spot worked out for this very spot (door to the lane), or none
	var face := place_face if (faces_lane(kind) and not is_nan(place_face) and at.distance_to(_face_spot) < 0.01) else NAN
	var as_placed := func(spot: Vector2, more: float) -> Array:
		if is_nan(face):
			return service_keep(kind, spot, more, turn)
		return service_shape({"kind": kind, "at": spot, "face": face, "turn": turn}, more)
	if Play.on and (Towns.is_well(kind) or bool(Households.cfg.services[kind].get("outpost", false))) and not charted_at(at):   # X3
		return "That island is not charted yet: send a boat to explore it (click a dock, Boats)."
	var on_deck := {}
	if kind == "dockhouse" and dockhouse_fixed() and land == "island":   # H3: it stands on a dock or pier, not on the shore
		on_deck = dockhouse_spot(clicked)
		dry_dir = on_deck.get("dir", Vector2.ZERO)
		dry_at = on_deck.get("at", at)
		if not bool(on_deck.ok):
			return str(on_deck.why)
	else:
		dry_dir = Vector2.ZERO
	var chk := Households.place_check(kind, at, springs(), services, fountains_anywhere) if on_deck.is_empty() else {"ok": true, "at": on_deck.at, "why": ""}
	if not chk.ok:
		return chk.why
	at = chk.at
	var second_of := {}                                      # B4: a second well belongs to the town whose well is near
	if Towns.is_second(kind):
		second_of = second_town(at)
		if second_of.is_empty():
			return "A second well stands on a spring within %d m of its town's well." % int(Towns.cfg.second_well.near)
	if (Towns.is_well(kind) or Towns.is_second(kind)) and Towns.natural() and hill:       # follow-on B: its outline from the ground, before anything is measured against it
		Towns.set_shape(at, PiazzaShape.make(at, PI * pow(float(Towns.cfg.piazza_radius), 2.0), func(x, z): return height_raw(x, z), Towns.cfg.natural_piazza))
	var extra := {}
	if not on_deck.is_empty():                                # H3: on its dock or pier
		extra = {"dir": on_deck.dir, "level": 1, "on": str(on_deck.get("on", "pier"))}
	elif bool(Households.cfg.services[kind].get("shore", false)):      # a harbour piece goes to the water's edge (B1)
		var snap := shore_snap(at)
		if not snap.ok:
			return "A %s stands at the water's edge: click on the shore." % str(Households.cfg.services[kind].name)
		at = snap.at
		extra = {"dir": snap.dir, "level": 1}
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
	var town_why := Towns.stall_check(kind, at, services, float(Households.cfg.services.pad))
	if town_why == "":
		town_why = Towns.front_check(kind, at, services)       # the osteria fronts a piazza (G3)
	if town_why != "":
		return town_why
	if Towns.fronts(kind):                                    # and faces its well
		var fw: Dictionary = services[Towns.front_town(at, services)]
		extra = {"dir": ((fw.at as Vector2) - at).normalized()}
	if bool(Households.cfg.services[kind].get("outpost", false)):   # J5: a camp at a resource across the sea
		var res := outpost_resource(at)
		if res.is_empty():
			return "An outpost camp stands at a quarry rock or a wood: click on one, on an island other than the town's own."
		if Play.on and Island.which(at.x, at.y) == Island.which((Towns.book(Towns.active).at as Vector2).x, (Towns.book(Towns.active).at as Vector2).y):
			return "An outpost is for a resource across the sea. On %s's own island give a house that trade." % str(Towns.book(Towns.active).name)
		if Play.on and _dock_of(Towns.active) == null:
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
			if str(o.kind) == str(NK.kind) and (o.at as Vector2).distance_to(at) <= float(NK.within) and (not Play.on or int(o.get("town", 0)) == Towns.nearest_id(at, services)):
				if best < 0 or (o.at as Vector2).distance_to(at) < (services[best].at as Vector2).distance_to(at):
					best = i
		if best < 0:
			return str(NK.why)
		extra = {"dir": ((services[best].at as Vector2) - at).normalized()}
	if at.distance_to(clicked) > 0.01:
		face = NAN                                               # it was moved by a rule of its own: not where the facing was worked out
	var own: Array = as_placed.call(at, 0.0) if on_deck.is_empty() else dockhouse_rect({"at": at, "dir": on_deck.dir, "level": 1})
	dry_at = at
	for s in services:                                        # whole buildings (B1) keep their footprint free of other placed things
		if Towns.is_piazzetta(str(s.kind)) and Trades.sells(kind):   # B2: a stall stands on a piazzetta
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
			if bool(SR.get("on", false)) and not S0.has("sit") and not bool(S0.get("terrace", false)) and not bool(S0.get("own_base", false)):
				var slope := (hi - lo) / maxf(0.5, p_hi.distance_to(p_lo))
				var steep_most := float(S0.get("too_steep", SR.get("too_steep", 0.42)))   # M1: a building made for steep ground has its own limit
				if slope > steep_most or hi - lo > float(SR.get("base_most", 4.5)):
					return "The ground is too steep there for a %s (%.2f m up per metre; at most %.2f): it needs a gentler spot." % [S0.name, slope, steep_most]
				if hi - lo > float(SR.get("base_from", 0.3)):
					base = {"y": hi, "low": lo}
			elif hi - lo > float(S0.get("drop", Households.cfg.services.building_drop)):
				return "The ground is too steep there for a %s: it needs a flatter spot." % S0.name
	var sq: Array = (as_placed.call(at, float(Households.cfg.services.clear) if keep_clear else 0.0) if on_deck.is_empty() else own)
	for h in plots.houses:
		if Plots._inside(h.poly, at) or (keep_clear and Plots._overlap(h.poly, sq)):
			if Towns.is_well(kind) or Towns.is_second(kind):
				return "Houses stand too close to this spring: the piazza needs %.0f m clear all round the well." % float(Towns.cfg.piazza_radius)
			return "There is a house there." if Plots._inside(h.poly, at) else "Too close to a house: it needs %.1f m clear all round." % float(Households.cfg.services.clear)
	var taken := approved_under(sq) if Play.on else []        # F3: approved plots are never taken silently
	if not taken.is_empty() and not take_plots:
		if not dry:
			_take_warn = {"kind": kind, "at": clicked}
		return "That would take %d approved plot%s. Build on free ground, or click the same spot again to give %s up." % [taken.size(), "" if taken.size() == 1 else "s", "it" if taken.size() == 1 else "them"]
	var placed := {"kind": kind, "at": at, "y": height(at.x, at.y) if hill else 0.0}
	if not on_deck.is_empty():
		placed.y = 0.0
	if not base.is_empty():                                   # follow-on A: level at the uphill side, on a stone base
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
	if Play.on:                                               # F1: every placed thing belongs to one town, which pays for it
		var later_well := Towns.is_well(kind) and bool(Towns.book(0).placed)
		var free_well := later_well and bool(Coin.cfg.get("founding_well_free", true))   # issue 21: a new town's well costs nothing; no town pays for another's
		var payer := Towns.active if (later_well or extra.has("outpost")) else owner_town(at)   # a new town is founded and paid for by the town shown in the top bar
		if Towns.is_stall(kind) or Towns.fronts(kind):
			var tw := Towns.town_at(at, services) if Towns.is_stall(kind) else Towns.front_town(at, services)
			if tw >= 0:
				payer = int(services[tw].get("town", 0))
		if not second_of.is_empty():                            # B4: its own town pays, in coin and in stone for the levelling
			payer = int(second_of.town)
			if level_cost(at) + Coin.cost_stone(kind) > int(Towns.book(payer).stock.get("stone", 0)):
				return "Levelling this piazza takes %d stone and %s has %d." % [level_cost(at), str(Towns.book(payer).name), int(Towns.book(payer).stock.get("stone", 0))]
		if not bool(Towns.book(payer).founded):
			payer = 0
		var by_boat := later_well and bool(Founding.cfg().on) and not boat_load.is_empty()   # J3: a loaded boat waits at a dock
		if by_boat:
			payer = int(boat_load.from)
			var bwhy := Voyages.cannot(str(boat_load.boat), boat_load.cargo, int(boat_load.settlers), Towns.book(payer), jobless_homes(payer).size())
			if bwhy != "":
				return bwhy
			var well_coin := 0 if free_well else Coin.cost(kind)
			if Voyages.coin_needed(boat_load.cargo) + well_coin > int(Towns.book(payer).purse):
				return "%s cannot pay for both the well (%d coin) and the boat's load (%d coin): it has %d." % [str(Towns.book(payer).name), well_coin, Voyages.coin_needed(boat_load.cargo), int(Towns.book(payer).purse)]
		elif later_well and bool(Founding.cfg().on) and Island.isles.size() > 1 and Island.which(at.x, at.y) != Island.which((Towns.book(payer).at as Vector2).x, (Towns.book(payer).at as Vector2).y):
			return "That spring is across the sea. Load a boat first: click one of the town's docks and choose what it carries."
		elif later_well and bool(Founding.cfg().on) and second_of.is_empty() and no_land_way(Towns.book(payer).at, at):   # N2: a spring beyond a cliff is reached like one across the sea
			return str(plots.cfg.lane.cliff.spring_words)
		if Towns.is_well(kind) and later_well and not bool(Founding.cfg().on) and level_cost(at) > int(Towns.book(payer).stock.get("stone", 0)):   # L1
			return "Levelling this piazza takes %d stone and %s has %d." % [level_cost(at), str(Towns.book(payer).name), int(Towns.book(payer).stock.get("stone", 0))]
		var poor := "" if free_well else Coin.cannot_afford(kind, payer)   # it costs coin (v1.60)
		if poor != "":
			return poor
		if not over_water.is_empty() and int(Towns.book(payer).stock.get("stone", 0)) < Coin.cost_stone(kind) + int(over_water.stone):   # X4
			return "Its footing in the water takes %d stone more (%.1f m deep); %s has %d stone in all." % [int(over_water.stone), float(over_water.depth), str(Towns.book(payer).name), int(Towns.book(payer).stock.get("stone", 0))]
		if dry:                                                 # issue 14: the ghost asks "could it go here?" and changes nothing
			return ""
		if not free_well:
			Coin.pay(kind, payer)
		else:
			Coin.last_stone = ""
		if not over_water.is_empty():
			var pb := Towns.book(payer)
			pb.stock["stone"] = int(pb.stock.get("stone", 0)) - int(over_water.stone)
			if Origins.on:
				Origins.spend(pb, int(over_water.stone))
			Records.note(payer, "stone", "building", int(over_water.stone))
		if Coin.last_stone != "":
			placed["stone"] = Coin.last_stone                    # M1: what it is built of
			placed["roof"] = Origins.roof_for(Towns.book(payer))   # M2: slate if the paying town holds slate
		placed["town"] = payer
		if Towns.is_second(kind):                               # B4: levelled and paid for at once; no site, no book
			var lv2 := level_cost(at)
			if Levelling.on and hill:
				placed["pad_y"] = Levelling.default_y(level_heights(at))
			if lv2 > 0:
				Towns.book(payer).stock["stone"] = int(Towns.book(payer).stock.get("stone", 0)) - lv2
				Records.note(payer, "stone", "building", lv2)
		if Towns.is_well(kind):
			var as_site := later_well and bool(Founding.cfg().on)
			var lv_cost := level_cost(at) if later_well else 0     # L1: the first well of a game is levelled for nothing
			if Levelling.on and hill:
				placed["pad_y"] = Levelling.default_y(level_heights(at))
			if lv_cost > 0 and not as_site:                       # founding switched off: the paying town pays at once
				Towns.book(payer).stock["stone"] = int(Towns.book(payer).stock.stone) - lv_cost
				Records.note(payer, "stone", "building", lv_cost)
			placed["town"] = Towns.open_book(at, Towns.name_for(at, _named_places(), Towns.books.size() + (0 if not later_well else 1)), not as_site, payer if later_well else -1)
			if as_site:
				placed["site"] = Founding.new_site()                # a later town starts as a construction site (T2)
				if lv_cost > 0:
					placed.site["level_stone"] = lv_cost              # L1: the site wants this much more stone
				placed.site["from"] = payer
				if by_boat:                                         # J3: its goods come by sea, not along a lane
					placed.site["boat"] = true
					send_boat(at)
			elif not later_well:
				show_town(0)
	if dry:
		return ""
	if turn != 0:
		placed["turn"] = turn
	if not is_nan(face):
		placed["face"] = face
	placed.merge(extra)
	if placed.has("pad_y"):
		Levelling.pads.append(pad_of(at, float(placed.pad_y)))
		Levelling.pads_new()
	for h in taken:                                           # the player agreed: these plots lose their approval
		Play.unapprove(h)
	_take_warn = {}
	services.append(placed)
	_save_services()
	if Households.on or Towns.has_piazza(kind) or (keep_clear and _stands_on_plan(sq)):
		refresh(false)                                         # the houses' looks follow; a plot under it stays empty
	else:
		services_changed()
	return ""


## B4: the founded town whose well is near enough for a second well at `at` (on the same island): {} or
## {"index", "town", "dist"}.
func second_town(at: Vector2) -> Dictionary:
	return Towns.second_for(at, services, func(a: Vector2, b: Vector2) -> bool: return Island.which(a.x, a.y) == Island.which(b.x, b.y))


## B4: must the game ask "a new town, or a second well"? Only for a well, in the game proper, on a free spring
## near a founded town. {} = no question; else {"at": the spring, "town", "index", "dist", "name"}.
func second_question(kind: String, at: Vector2) -> Dictionary:
	if not Play.on or not Towns.is_well(kind) or not bool(Towns.book(0).placed):
		return {}
	var chk := Households.place_check(kind, at, springs(), services, fountains_anywhere)
	if not chk.ok:
		return {}                                              # not a spot a well can go: the usual reason is shown
	var near := second_town(chk.at)
	if near.is_empty():
		return {}
	near["at"] = chk.at
	near["name"] = str(Towns.book(int(near.town)).name)
	return near


## B4: the answer. "town" = found a new town there, as any later well does; "second" = a second well for the
## town nearby. Returns "" or the reason it could not be built. Nothing is remembered for the next time.
func answer_second(at: Vector2, choice: String) -> String:
	var why := place_service(str(Towns.cfg.well) if choice == "town" else str(Towns.cfg.second_well.kind), at)
	return why


## B4: the question itself: a small box in the middle of the screen, asked every time.
var second_box: PanelContainer
func _ask_second(spot: Vector2) -> void:
	var q := second_question(place_kind, spot)
	if q.is_empty():
		return
	_close_second()
	var Z: Dictionary = Towns.cfg.second_well
	second_box = PanelContainer.new()
	second_box.name = "SecondAsk"
	second_box.add_theme_stylebox_override("panel", GameUI.panel_style(true))
	picker.get_parent().add_child(second_box)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	second_box.add_child(box)
	HouseCard._label(box, str(Z.ask) % [int(round(float(q.dist))), str(q.name)], "heading")
	var at: Vector2 = q.at
	var done := func(choice: String) -> void:
		_close_second()
		if choice == "":
			return
		note = answer_second(at, choice)
		_ghost = {}
		if note == "":
			note = ("A new town is founded." if choice == "town" else "%s has a second well." % str(q.name))
		elif game_ui:
			game_ui.toast(note)
		_status()
	var sk := str(Z.kind)
	var b2 := GameUI.style_button(_button(box, str(Z.second) % str(q.name), str(Z.tip_second) % [str(q.name), Coin.price(sk), level_cost(at)], func(): done.call("second")), true)
	b2.name = "AskSecond"
	var b1 := GameUI.style_button(_button(box, str(Z.new_town), str(Z.tip_new), func(): done.call("town")))
	b1.name = "AskTown"
	var b0 := GameUI.style_button(_button(box, str(Z.cancel), "Build nothing here.", func(): done.call("")))
	b0.name = "AskCancel"
	second_box.reset_size()
	second_box.position = (get_viewport().get_visible_rect().size - second_box.size) * 0.5


func _close_second() -> void:
	if second_box != null and is_instance_valid(second_box):
		second_box.queue_free()
	second_box = null


## Is this placed thing a whole building with its own footprint (B1's piazza-scene buildings,
## F4's Blender-made ones)? They keep clear of other placed things and want fairly level ground.
## Issue 14: the place tool's ghost follows the mouse: where a click would put the building, and
## whether it can go there (a dry run of place_service; nothing changes). Worked out again only
## when the mouse has moved a little or the building was turned.
func _update_ghost() -> void:
	if Towns.is_piazzetta(place_kind) or place_kind in ["pier", "breakwall", "quay"]:   # B1, H1, L4, Q1: drawn, not placed: it has no ghost
		_ghost = {}
		return
	var spot := place_spot(place_kind, _hover)
	if not _ghost.is_empty() and str(_ghost.kind) == place_kind and int(_ghost.turn) == place_turn and (_ghost.hover as Vector2).distance_to(_hover) < float(Play.cfg.get("place", {}).get("ghost_step", 0.4)):
		return
	dry_at = spot
	var why := place_service(place_kind, spot, false, true)
	_ghost = {"kind": place_kind, "at": dry_at, "turn": place_turn, "why": why, "hover": _hover}
	if place_kind == "dockhouse" and dry_dir != Vector2.ZERO:   # H3: its footprint on the pier
		_ghost["dir"] = dry_dir
		_ghost["level"] = 1
	if faces_lane(place_kind) and not is_nan(place_face) and dry_at.distance_to(_face_spot) < 0.01:
		_ghost["face"] = place_face
	note = why if why != "" else "Click to build here: %s." % Coin.price(place_kind)   # overnight 4: the cost, where it can go
	if place_kind == "slipway" and why == "" and ramp_joins_on() and hill:   # W2: will it join?
		var snap := shore_snap(spot)
		if snap.ok:
			var way := ramp_join_at(snap.at, snap.dir)
			var jk := str(way.get("kind", "ground"))
			_ghost["joins"] = way
			_ghost["ramp"] = [snap.at, snap.dir]
			note = str(RampJoin.cfg().words[jk]) + " " + note
	if game_ui:
		game_ui.update.call_deferred()


## Issue 14: can this kind be turned with R / T? Whole buildings that do not face something by rule.
static func can_turn(kind: String) -> bool:
	var S: Dictionary = Households.cfg.services.get(kind, {})
	if faces_lane(kind):                                       # R8: every building that faces a lane can be turned by hand too
		return true
	return S.has("half") and not S.has("sit") and not bool(S.get("shore", false)) and not S.has("near_kind") and not Towns.is_well(kind) and not bool(S.get("own_base", false))


## Issue 14: where a click with the Build tool puts a whole building: next to the nearest lane if
## one is within snap metres (its side against the lane's edge), else where the mouse is.
func place_spot(kind: String, at: Vector2) -> Vector2:
	var S: Dictionary = Households.cfg.services.get(kind, {})
	var P: Dictionary = Play.cfg.get("place", {})
	place_face = NAN
	var facing := faces_lane(kind) and bool(P.get("face", true))
	if not (S.has("half") or facing) or Towns.is_well(kind) or bool(S.get("shore", false)) or plots.lines.is_empty() or not bool(P.get("snap", true)):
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
		return _face_spot
	var hx := float(S.half[t % 2])
	var hz := float(S.half[(t + 1) % 2])
	var reach := absf(dir.x) * hx + absf(dir.y) * hz            # how far the footprint reaches towards the lane
	return q + dir * (plots.half_w + float(P.get("snap_gap", 0.6)) + reach)


## R8: the way a building's door looks on the map when it is turned `yaw` about the upright.
static func door_dir(kind: String, yaw: float) -> Vector2:
	var d: Array = Households.cfg.services.get(kind, {}).get("door", [0, 1])
	return Vector2(cos(yaw), -sin(yaw)) * float(d[0]) + Vector2(sin(yaw), cos(yaw)) * float(d[1])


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
	saved_services = []
	for s in services:
		var keep := {"land": land, "kind": s.kind, "at": s.at, "off": s.get("off", [])}
		for k in s:                                           # v1.141: every detail that can be written (was: dir, level, town, site)
			if not keep.has(k):
				var c: Variant = SaveGame._clean(s[k])
				if c != null:
					keep[k] = c
		saved_services.append(keep)


## Does this square touch any plot of the plan (built or not)?
func _stands_on_plan(sq: Array) -> bool:
	for h in _planned:
		if Plots._overlap(h.poly, sq):
			return true
	return false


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


## Take away the service nearest a spot, if one is within reach of the click. True if one went. that (if given) = this very one
## (D3: a quay's panel took away the pier that starts from it, if that began near its middle).
func remove_service(at: Vector2, that := {}) -> bool:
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
		if str(services[i].kind) == "quay" and services[i].has("poly"):   # Q1: anywhere on it, but what stands on it first
			d = 2.9 if Quay.away(services[i].poly, at) <= 0.0 else 9.0
		if d < bd:
			bd = d
			best = i
	if best < 0:
		return false
	if str(services[best].kind) == Cisterns.KIND:
		_drop_cottages(services[best])
	var town_why := Towns.remove_check(best, services)
	if town_why == "" and str(services[best].kind) in ["dock", "pier"]:   # H1: not while a pier leaves from it
		var mine := Piers.line_of(services[best], dock_length() - Piers.head())
		for o in services:
			if o != services[best] and str(o.kind) == "pier" and str(o.get("from", "shore")) == "pier" and Piers.dist(mine, o.at) <= float(Piers.cfg.joined_within):
				town_why = "Take away the pier that leaves from it first."
			if str(o.kind) == "dockhouse" and str(o.get("on", "")) == "pier" and Piers.dist(mine, o.at) <= float(Piers.cfg.joined_within):   # H3
				town_why = "Take away the dockhouse that stands on it first."
	if town_why != "":
		note = town_why
		if game_ui:
			game_ui.toast(town_why)
		return false
	var gone: Dictionary = services[best]
	var gt := int(gone.get("town", 0))
	if Play.on and Towns.is_well(str(gone.kind)) and not gone.has("site"):   # F1: a town with people or buildings keeps its well
		var busy := Play.families(gt) > 0
		for s in services:
			if s != gone and int(s.get("town", 0)) == gt:
				busy = true
		if busy:
			note = "A town's well cannot be taken away while families live there or its buildings stand."
			if game_ui:
				game_ui.toast(note)
			return false
	if Towns.is_piazzetta(str(gone.kind)):                     # B1: not while stalls stand on it
		for o in services:
			if o != gone and Towns.is_stall(str(o.kind)) and Towns.on_piazza(gone.at, o.at):
				note = "Take its stalls away first: a piazzetta cannot go while stalls stand on it."
				if game_ui:
					game_ui.toast(note)
				return false
	if str(gone.kind) == "quay" and quays().holds(gone) != "":   # Q1
		note = str(Quay.cfg.words.stands) % quays().holds(gone)
		if game_ui:
			game_ui.toast(note)
		return false
	var sq := service_shape(gone, float(Households.cfg.services.clear))
	if Play.on:
		if gone.has("site"):                                    # what was carried there goes back to the town that sent it
			var fb := Towns.book(int(gone.site.get("from", 0)))
			fb.purse = int(fb.purse) + int(gone.site.coin)
			Origins.gain_parts(fb, Origins.heap(gone.site))      # M1: it comes back as what it was
			fb.stock["stone"] = int(fb.stock.get("stone", 0)) + int(gone.site.stone)
			Records.note(int(fb.id), "coin", "back", int(gone.site.coin))
			Records.note(int(fb.id), "stone", "back", int(gone.site.stone))
			Coin.refund(str(gone.kind), int(gone.site.get("from", 0)))
		elif str(gone.kind) == "quay":                          # Q1: part of its stone and coin comes back
			var qb := Towns.book(gt)
			var qback := Quay.back(gone.get("paid", {}), float(Coin.cfg.refund_share))
			qb.stock["stone"] = int(qb.stock.get("stone", 0)) + int(qback.stone)
			qb.purse = int(qb.purse) + int(qback.coin)
			if int(qback.stone) > 0:
				Origins.gain(qb, str(qb.get("stone_origin", "plain")), int(qback.stone))
			Records.note(int(qb.id), "stone", "back", int(qback.stone))
			Records.note(int(qb.id), "coin", "back", int(qback.coin))
			note = str(Quay.cfg.words.back) % [int(qback.stone), int(qback.coin)]
		elif str(gone.kind) == "breakwall":                     # L4: part of its stone comes back
			var wb := Towns.book(gt)
			var wback := Breakwall.back(gone.get("paid", {}), float(Coin.cfg.refund_share))
			wb.stock["stone"] = int(wb.stock.get("stone", 0)) + int(wback.stone)
			if int(wback.stone) > 0:
				Origins.gain(wb, str(wb.get("stone_origin", "plain")), int(wback.stone))
			Records.note(int(wb.id), "stone", "back", int(wback.stone))
			note = str(Breakwall.cfg.words.back) % int(wback.stone)
		elif str(gone.kind) == "pier":                          # H1: part of its wood and stone comes back
			var pb2 := Towns.book(gt)
			var back := Piers.back(gone.get("paid", {}), float(Coin.cfg.refund_share))
			pb2.stock["wood"] = int(pb2.stock.get("wood", 0)) + int(back.wood)
			pb2.stock["stone"] = int(pb2.stock.get("stone", 0)) + int(back.stone)
			pb2.purse = int(pb2.purse) + int(back.coin)
			if int(back.stone) > 0:
				Origins.gain(pb2, str(pb2.get("stone_origin", "plain")), int(back.stone))
			Records.note(int(pb2.id), "wood", "back", int(back.wood))
			Records.note(int(pb2.id), "stone", "back", int(back.stone))
			note = "Took the pier away: %s came back." % Piers.price(back)
		else:
			Coin.refund(str(gone.kind), gt)                       # part of its price comes back to its town (v1.60)
	services.remove_at(best)
	if str(gone.kind) == "quay":
		quays().forget()
		quays_changed()
	if str(gone.kind) in ["breakwall", "pier"]:                # L4: boats may sail where it stood
		_pier_sig = "-"
		_sync_pier_blocks()
	if Play.on and Towns.is_well(str(gone.kind)):
		Towns.close_book(gt)
		Records.drop(gt)
		for i in Play.approved.size():                          # plots approved for it go to whichever town is nearest now
			if i < Play.approved_town.size() and int(Play.approved_town[i]) == gt:
				Play.approved_town[i] = owner_town(Play.approved[i], true)
	_save_services()
	if Households.on or Towns.on or (keep_clear and _stands_on_plan(sq)):
		refresh(false)                                         # a plot it stood on can be built again
	else:
		services_changed()
	return true


# ---- B1 (v1.186): piazzettas, small squares the player draws ----

var pz_keep := false                           # B5: the note holds the last answer until the next click
var pz_pts: Array = []                       # the corners clicked so far: none, the first corner, or one whole side

## The square three points make: `a` to `b` is one side, `c` says how deep and on which side. Sides are
## held between the shortest and longest a piazzetta may have (towns.json piazzetta). Counter-clockwise.
static func piazzetta_rect(a: Vector2, b: Vector2, c: Vector2) -> PackedVector2Array:
	var Z: Dictionary = Towns.cfg.piazzetta
	var side := b - a
	if side.length() < 0.05:
		return PackedVector2Array()
	var u := side.normalized()
	var w := clampf(side.length(), float(Z.side_min), float(Z.side_max))
	var n := Vector2(-u.y, u.x)
	var d := (c - a).dot(n)
	var deep := clampf(absf(d), float(Z.side_min), float(Z.side_max))
	deep = clampf(deep, w / float(Z.aspect_max), w * float(Z.aspect_max))
	deep = minf(deep, float(Z.area_max) / w)
	var nn := n * (deep if d >= 0.0 else -deep)
	return PiazzaShape._ccw(PackedVector2Array([a, a + u * w, a + u * w + nn, a + nn]))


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
	var tid := owner_town(at) if Play.on else Towns.active
	if not bool(Towns.book(tid).founded):
		tid = 0
	out.town = tid
	out.stone = int(ceil(float(out.area) / 100.0 * float(Z.stone_per_100m2)))
	if Levelling.on and hill:                                  # the levelling, as the main piazza: the stone the slope asks for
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
	if Play.on:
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
	if Play.on:
		var b := Towns.book(tid)
		var st := int(plan.stone) + int(plan.level_stone)
		b.purse = int(b.purse) - int(plan.coin)
		Records.note(int(b.id), "coin", "building", int(plan.coin))
		if st > 0:
			if Origins.on:
				Origins.spend(b, st)
			b.stock["stone"] = int(b.stock.get("stone", 0)) - st
			Records.note(int(b.id), "stone", "building", st)
		placed["paid"] = {"coin": int(plan.coin), "stone": st}
	services.append(placed)
	_save_services()
	refresh(true)
	return ""


# ---- Plan H1 (v1.198): piers drawn like paths. Rules in scripts/piers.gd ----

var pier_pts: Array = []                      # the first click of a pier being drawn (where it starts), or none
var pier_keep := false                        # the note holds the last answer until the next click
var _pier_sig := "-"                          # which piers the sea lanes were last told about


## The pier a first click at `first` and a second at `to` would make, and whether it may be built:
## {"why": "" or the reason, "at", "dir", "n", "len", "from": "shore" or "pier", "town", "cost"}.
func pier_plan(first: Vector2, to: Vector2) -> Dictionary:
	Piers.ready()
	var Z: Dictionary = Piers.cfg
	var out := {"why": "", "from": "shore", "town": Towns.active}
	var dock_walk := dock_length() - Piers.head()
	var parent = null
	var bd := float(Z.start_snap)
	for s in services:
		if str(s.kind) in ["dock", "pier"] and not s.has("site"):
			var dd := Piers.dist(Piers.line_of(s, dock_walk), first)
			if dd <= bd:
				bd = dd
				parent = s
	var at := first
	var dir := Vector2(1, 0)
	var sea := Vector2.ZERO
	if parent != null:
		var j := Piers.join(Piers.line_of(parent, dock_walk), first, to)
		at = j.at
		dir = j.dir
		out.from = "pier"
		out["how"] = str(j.how)
		out.town = int(parent.get("town", 0))
	else:
		var snap := shore_snap(first)
		if not snap.ok:
			out.why = str(Z.words.start)
			return out
		at = snap.at
		sea = snap.dir
		dir = (to - at).normalized() if to.distance_to(at) > 0.5 else sea
	var n := Piers.units((to - at).dot(dir))
	out["at"] = at
	out["dir"] = dir
	out["n"] = n
	out["len"] = Piers.length(n)
	out["cost"] = Piers.cost(n, parent == null)
	var L := {"at": at, "dir": dir, "walk": n * Piers.unit(), "len": Piers.length(n)}
	if Play.on and land == "island" and not charted_at(at):
		out.why = "That island is not charted yet: send a boat to explore it (click a dock, Boats)."
		return out
	if parent == null and dir.dot(sea) < 0.2:                  # along the shore or inland
		out.why = str(Z.words.land)
		return out
	var side := Vector2(-dir.y, dir.x)
	var d0 := float(Z.shore_allow) if parent == null else 0.3
	while d0 <= float(L.len) + 0.01:                            # no part over land
		var hw := (float(Z.walk_width) if d0 <= float(L.walk) else float(Z.head_width)) * 0.5
		for off in [-hw, 0.0, hw]:
			var q: Vector2 = at + dir * d0 + side * float(off)
			if height(q.x, q.y) > float(Z.land_above):
				out.why = str(Z.words.land)
				return out
		d0 += 1.2
	var mine := Piers.shapes(L, 0.0, 0.5)
	for o in services:
		if o.has("site"):
			continue
		var theirs := []
		var words := str(Z.words.building) % str(Households.cfg.services.get(str(o.kind), {}).get("name", o.kind))
		if str(o.kind) in ["dock", "pier"]:
			theirs = Piers.shapes(Piers.line_of(o, dock_walk), float(Z.gap) if o != parent else 0.0)
			words = str(Z.words.pier) % str(o.kind)
		elif Towns.is_well(str(o.kind)) or Towns.is_piazzetta(str(o.kind)):
			continue
		else:
			theirs = [service_shape(o, float(Z.gap))]
		for a in mine:
			for b in theirs:
				if Plots._overlap(a, b):
					out.why = words
					return out
	if bool(Z.steer) and land == "island" and bool(SeaLanes.cfg.get("on", true)) and SeaLanes.is_set():   # boats must still get out
		var ways := []                                           # every course sailed today, and every dock's own way to the open sea
		for c in boat_courses():
			var pts := PackedVector2Array(c)
			if pts.size() >= 2:
				ways.append([pts[0], pts[pts.size() - 1]])
		for s in services:
			if str(s.kind) == "dock" and not s.has("site"):
				var dl := Piers.line_of(s, dock_walk)
				var berth: Vector2 = (dl.at as Vector2) + (dl.dir as Vector2) * (float(dl.len) + 6.0)
				ways.append([berth, berth + (dl.dir as Vector2) * float(Z.get("open_sea", 150.0))])
		SeaRocks.ignore = true                                   # K1: a rock is never why a pier is refused
		_pier_sig = "-"
		_sync_pier_blocks()
		var open := []                                           # the ways that are open now: only those can be shut by this pier
		for w in ways:
			open.append(SeaLanes.reaches(w[0], w[1]))
		var polys := _pier_block_polys()
		polys.append_array(Piers.shapes(L, float(Z.course_keep)))
		SeaLanes.set_blocks(polys)
		var shut := false
		for i in ways.size():
			if bool(open[i]) and not SeaLanes.reaches(ways[i][0], ways[i][1]):
				shut = true
		SeaRocks.ignore = false
		_pier_sig = "-"
		_sync_pier_blocks()
		if shut:
			out.why = str(Z.words.course)
			return out
	if Play.on:
		var b := Towns.book(int(out.town))
		var whose := "the town" if str(b.name) == "" else str(b.name)
		if int(out.cost.wood) > int(b.stock.get("wood", 0)):
			out.why = "It needs %d wood and %s has %d." % [int(out.cost.wood), whose, int(b.stock.get("wood", 0))]
		elif int(out.cost.stone) > int(b.stock.get("stone", 0)):
			out.why = "It needs %d stone and %s has %d." % [int(out.cost.stone), whose, int(b.stock.get("stone", 0))]
		elif int(out.cost.coin) > int(b.purse):
			out.why = "It costs %d coin and %s has %d." % [int(out.cost.coin), whose, int(b.purse)]
	return out


## Build the pier of this plan: paid for by its town in wood and stone. "" or why not.
func place_pier(plan: Dictionary) -> String:
	if str(plan.why) != "":
		return str(plan.why)
	var tid := int(plan.town)
	var placed := {"kind": "pier", "at": plan.at, "y": 0.0, "dir": plan.dir, "n": int(plan.n), "from": str(plan.from), "town": tid, "level": 1}
	if Play.on:
		var b := Towns.book(tid)
		var c: Dictionary = plan.cost
		b.stock["wood"] = int(b.stock.get("wood", 0)) - int(c.wood)
		Records.note(int(b.id), "wood", "building", int(c.wood))
		if int(c.stone) > 0:
			if Origins.on:
				Origins.spend(b, int(c.stone))
			b.stock["stone"] = int(b.stock.get("stone", 0)) - int(c.stone)
			Records.note(int(b.id), "stone", "building", int(c.stone))
		if int(c.coin) > 0:
			b.purse = int(b.purse) - int(c.coin)
			Records.note(int(b.id), "coin", "building", int(c.coin))
		placed["paid"] = c.duplicate()
	services.append(placed)
	_save_services()
	_sync_pier_blocks()
	if Households.on:
		refresh(false)                                         # fishing houses near it land their catch
	else:
		services_changed()
	return ""


## The docks and piers of each harbour: [[placed thing, ...], ...]. Joined docks and piers are one harbour.
func harbours() -> Array:
	var things := []
	var lines := []
	for s in services:
		if str(s.kind) in ["dock", "pier"] and not s.has("site"):
			things.append(s)
			lines.append(Piers.line_of(s, dock_length() - Piers.head()))
	var g := Piers.groups(lines)
	var by := {}
	for i in things.size():
		if not by.has(g[i]):
			by[g[i]] = []
		by[g[i]].append(things[i])
	return by.values()


## The harbour this dock or pier is part of: {"things", "metres": deck length in all, "piers": how many}.
func harbour_of(s: Dictionary) -> Dictionary:
	for grp in harbours():
		if grp.has(s):
			var m := 0.0
			var np := 0
			for o in grp:
				m += float(Piers.line_of(o, dock_length() - Piers.head()).len)
				np += 1 if str(o.kind) == "pier" else 0
			return {"things": grp, "metres": m, "piers": np}
	return {"things": [s], "metres": 0.0, "piers": 0}


func _pier_block_polys() -> Array:
	var polys := []
	Breakwall.ready()                                         # v1.277: a save with a breakwall asks this before anything else has read its numbers
	for s in services:
		if str(s.kind) == "pier" and not s.has("site"):
			polys.append_array(Piers.shapes(Piers.line_of(s, 0.0), float(Piers.cfg.course_keep)))
		if str(s.kind) == "breakwall" and s.has("pts"):        # L4: boats sail round a breakwall
			polys.append_array(Breakwall.shapes(s.pts, float(Breakwall.cfg.keep)))
		if str(s.kind) == "quay" and s.has("poly"):            # Q1
			Quay.ready()
			polys.append_array(Quay.parts(s.poly, float(Quay.cfg.boats_keep)))
	polys.append_array(SeaRocks.blocks())                     # K1: and round the big rocks at Cala (not in shut-in checks)
	return polys


## K1: every way a boat must keep: the day's courses, and each dock's, pier's and boat ramp's way to the open sea.
func _sea_ways() -> Array:
	var Z: Dictionary = Piers.cfg
	var ways := []
	for c in boat_courses():
		var cp := PackedVector2Array(c)
		if cp.size() >= 2:
			ways.append([cp[0], cp[cp.size() - 1]])
	for s in services:
		if s.has("site"):
			continue
		if str(s.kind) in ["dock", "pier"]:
			var dl := Piers.line_of(s, dock_length() - Piers.head())
			var berth: Vector2 = (dl.at as Vector2) + (dl.dir as Vector2) * (float(dl.len) + 6.0)
			ways.append([berth, berth + (dl.dir as Vector2) * float(Z.get("open_sea", 150.0))])
		elif str(s.kind) == "quay" and s.has("poly"):          # Q3
			var ql := Piers.line_of(s, 0.0)
			var off: Vector2 = (ql.at as Vector2) + (ql.dir as Vector2) * (float(ql.len) + 6.0)
			ways.append([off, off + (ql.dir as Vector2) * float(Z.get("open_sea", 150.0))])
		elif str(s.kind) == "slipway":
			var sd: Vector2 = (s.get("dir", Vector2(1, 0)) as Vector2).normalized()
			var foot: Vector2 = (s.at as Vector2) + sd * 10.0
			ways.append([foot, foot + sd * float(Z.get("open_sea", 150.0))])
	return ways


## Tell the sea lanes where the piers are, when they have changed.
func _sync_pier_blocks() -> void:
	Piers.ready()
	var sig := ""
	if bool(Piers.cfg.steer):
		for s in services:
			if str(s.kind) == "pier" and not s.has("site"):
				sig += "%s,%s,%d;" % [str(s.at), str(s.get("dir", Vector2.ZERO)), int(s.get("n", 1))]
	for s in services:                                        # L4: breakwalls block the way too
		if str(s.kind) == "breakwall" and s.has("pts"):
			sig += "w%s;" % str(s.pts)
		if str(s.kind) == "quay" and s.has("poly"):
			sig += "q%d;" % hash(s.poly)
	if SeaRocks.on and land == "island" and not SeaRocks.ignore:   # K1: rocks in the way of what is built go
		SeaRocks.place()
		SeaRocks.update(services, dock_length() - Piers.head())
		sig += SeaRocks.sig()
	var base_sig := sig.trim_suffix(SeaRocks.sig()) if SeaRocks.sig() != "" else sig
	if sig == _pier_sig or not SeaLanes.is_set():
		return
	_pier_sig = sig
	SeaLanes.set_blocks(_pier_block_polys() if sig != "" else [])
	if SeaRocks.on and not SeaRocks.ignore and SeaRocks.sig() != "":
		SeaRocks.open_ways(_sea_ways(), func() -> void: SeaLanes.set_blocks(_pier_block_polys()))
		_pier_sig = base_sig + SeaRocks.sig()                  # rocks taken away for the way out: their new count


var depth_shade: MeshInstance3D = null        # H2: the water shaded by depth band while the Pier tool is picked
var _depth_shade_for := ""


## H2: while the Pier tool is picked the water round the town in hand is shaded by depth band, so the player
## sees how far out a pier must go: where only a gozzo can lie, where a tartana can, where any boat can.
## Deeper water (beyond shade.out_to) is left clear. Made when first wanted and when the town changes.
func _depth_shade_show() -> void:
	var want: bool = tool == "place" and place_kind == "pier" and land == "island" and Piers.on and berths_on
	if not want:
		if depth_shade:
			depth_shade.visible = false
		return
	Routes.ready()
	var Z: Dictionary = harbour_cfg().berths.shade
	var mid: Vector2 = Towns.book(Towns.active).at if Towns.books.has(Towns.active) and bool(Towns.book(Towns.active).placed) else _hover
	var key := "%s|%s" % [str(mid.snapped(Vector2(8, 8))), str(Z)]
	if depth_shade == null or _depth_shade_for != key:
		if depth_shade:
			depth_shade.queue_free()
		_depth_shade_for = key
		var t_need := Routes.depth_need("tartana")
		var l_need := Routes.depth_need("leudo")
		var cols := [Color(Z.gozzo[0], Z.gozzo[1], Z.gozzo[2], Z.gozzo[3]), Color(Z.tartana[0], Z.tartana[1], Z.tartana[2], Z.tartana[3]), Color(Z.any[0], Z.any[1], Z.any[2], Z.any[3])]
		var cell := float(Z.cell)
		var half := float(Z.get("around", 280.0))
		var lift := float(Z.lift)
		var verts := PackedVector3Array()
		var colours := PackedColorArray()
		var drawn := [0, 0, 0]
		var nn := int(half * 2.0 / cell)
		for j in nn:
			for i in nn:
				var q := mid + Vector2((i + 0.5) * cell - half, (j + 0.5) * cell - half)
				var deep := -height(q.x, q.y)
				if deep < float(harbour_cfg().berths.least_depth) or deep > float(Z.out_to):
					continue
				var band := 0 if deep < t_need else (1 if deep < l_need else 2)
				drawn[band] += 1
				var hc := cell * 0.5
				var v := [Vector3(q.x - hc, lift, q.y - hc), Vector3(q.x + hc, lift, q.y - hc), Vector3(q.x + hc, lift, q.y + hc), Vector3(q.x - hc, lift, q.y + hc)]
				for t in [0, 1, 2, 0, 2, 3]:
					verts.append(v[t])
					colours.append(cols[band])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_COLOR] = colours
		var mesh := ArrayMesh.new()
		if not verts.is_empty():
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		depth_shade = MeshInstance3D.new()
		depth_shade.name = "DepthShade"
		depth_shade.mesh = mesh
		depth_shade.material_override = mat
		depth_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		depth_shade.set_meta("drawn", drawn)
		add_child(depth_shade)
	depth_shade.visible = true


## Give up the first click and start the pier again. False when none was begun.
## L4 (v1.221): may a breakwall start here (on the shore, or at the end of a wall already there)? Returns the
## spot it starts at (snapped to the wall's end), or null.
func wall_start(at: Vector2):
	Breakwall.ready()
	for s in services:
		if str(s.kind) == "breakwall" and s.has("pts"):
			for e in [s.pts[0], s.pts[-1]]:
				if (e as Vector2).distance_to(at) <= float(Breakwall.cfg.join_m):
					return e
	for q in quays().standing():                              # G5: on the edge of a quay, towards the water
		if (q.at as Vector2).distance_to(at) > float(q.far) + 4.0:
			continue
		var from := float(Breakwall.cfg.join_m) if Quay.away(q.poly, at) > 0.0 else INF   # (a click anywhere on its paving means the edge in front)
		var spot = null
		for L in Quay.runs(q.poly, q.pts, 0.0, q.get("turns")):
			var e := Quay.nearest(L, at)
			if e[0] <= from:
				from = e[0]
				spot = Quay.spot(L, e[1])[0]
		if spot != null:
			return spot
	return at if wall_ashore(at, height) else null


## Is a wall's start there on the shore? ground(x, z) = the land as it is, or (height_raw) as it would be with nothing built on it.
static func wall_ashore(at: Vector2, ground: Callable) -> bool:
	return float(ground.call(at.x, at.y)) > -0.6 or range(8).any(func(k):
		var q := at + Vector2.from_angle(TAU * k / 8.0) * float(Breakwall.cfg.shore_m)
		return float(ground.call(q.x, q.y)) > 0.0)


## L4: why a wall along these corners may not be built ("" = it may), with stone, crossings and harbours checked.
func wall_check(pts: Array) -> String:
	Breakwall.ready()
	var others := []
	for o in services:
		if o.has("site") or str(o.kind) in ["breakwall", "quay"] or Towns.is_well(str(o.kind)) or Towns.is_piazzetta(str(o.kind)):
			continue
		if str(o.kind) in ["dock", "pier"]:
			others.append_array(Piers.shapes(Piers.line_of(o, dock_length() - Piers.head()), 0.5))
		else:
			others.append(service_shape(o, 0.5))
	var gone := 0.0
	for i in pts.size() - 1:                                  # G5: not over a quay either; it may start from its edge
		var far := (pts[i] as Vector2).distance_to(pts[i + 1])
		var side := (pts[i] as Vector2).direction_to(pts[i + 1]).orthogonal() * float(Breakwall.cfg.width) * 0.5
		var m := 0.0
		while m < far:
			var q := (pts[i] as Vector2).move_toward(pts[i + 1], m)
			if gone + m > 1.2 and not quays().at(q).is_empty() or gone + m > 4.0 and not (quays().at(q + side).is_empty() and quays().at(q - side).is_empty()):   # (nor close along its edge)
				return str(Breakwall.cfg.words.crosses)
			m += 0.5
		gone += far
	var why := Breakwall.why(pts, func(q: Vector2) -> float: return height(q.x, q.y), others, pts.size() > 0 and wall_start(pts[0]) != null)
	if why != "":
		return why
	if Play.on:
		var tid := owner_town(pts[0], true)
		var b := Towns.book(tid)
		var need := int(Breakwall.cost(Breakwall.length(pts)).stone)
		if need > int(b.stock.get("stone", 0)):
			return str(Breakwall.cfg.words.stone) % [str(b.name) if str(b.name) != "" else "The town", need, int(b.stock.get("stone", 0))]
	if wall_shuts(pts):
		return str(Breakwall.cfg.words.shut)
	return ""


## L4: would this wall shut a harbour in? Every dock's, pier's and boat ramp's way to the open sea, and every
## course sailed today, that is open now must stay open.
func wall_shuts(pts: Array) -> bool:
	return sea_shut_by(Breakwall.shapes(pts, float(Breakwall.cfg.keep)))


## The same for any shapes put in the water (Q1: a quay).
func sea_shut_by(shapes: Array) -> bool:
	if not SeaLanes.is_set():
		return false
	var Z: Dictionary = Piers.cfg
	var ways := []
	for c in boat_courses():
		var cp := PackedVector2Array(c)
		if cp.size() >= 2:
			ways.append([cp[0], cp[cp.size() - 1]])
	for s in services:
		if s.has("site"):
			continue
		if str(s.kind) in ["dock", "pier"]:
			var dl := Piers.line_of(s, dock_length() - Piers.head())
			var berth: Vector2 = (dl.at as Vector2) + (dl.dir as Vector2) * (float(dl.len) + 6.0)
			ways.append([berth, berth + (dl.dir as Vector2) * float(Z.get("open_sea", 150.0))])
		elif str(s.kind) == "quay" and s.has("poly"):          # Q3
			var ql := Piers.line_of(s, 0.0)
			var off: Vector2 = (ql.at as Vector2) + (ql.dir as Vector2) * (float(ql.len) + 6.0)
			ways.append([off, off + (ql.dir as Vector2) * float(Z.get("open_sea", 150.0))])
		elif str(s.kind) == "slipway":
			var sd: Vector2 = (s.get("dir", Vector2(1, 0)) as Vector2).normalized()
			var foot: Vector2 = (s.at as Vector2) + sd * 10.0
			ways.append([foot, foot + sd * float(Z.get("open_sea", 150.0))])
	_sync_pier_blocks()
	var before := SeaLanes.kept()                                # D3: put back below; finding every course again took half a second
	SeaRocks.ignore = true                                       # K1: a rock is never why a wall is refused
	SeaLanes.set_blocks(_pier_block_polys())
	var open := []
	for w in ways:
		open.append(SeaLanes.reaches(w[0], w[1]))
	var polys := _pier_block_polys()
	polys.append_array(shapes)
	SeaLanes.set_blocks(polys)
	var shut := false
	for i in ways.size():
		if bool(open[i]) and not SeaLanes.reaches(ways[i][0], ways[i][1]):
			shut = true
	SeaRocks.ignore = false
	SeaLanes.put_back(before)
	return shut


## L4: a click with the Breakwall tool: the start, then each corner.
func _wall_click() -> void:
	Breakwall.ready()
	if not Breakwall.on:
		note = "The Breakwall tool is switched off (Test tools)."
		_status()
		return
	if wall_pts.is_empty():
		var st = wall_start(_hover)
		if st == null:
			note = str(Breakwall.cfg.words.start)
			if game_ui:
				game_ui.toast(note)
		else:
			wall_pts = [st]
			note = str(Breakwall.cfg.words.next)
	else:
		var t0 := Time.get_ticks_msec()
		var try := wall_pts + [_hover]
		var why := Breakwall.why(try, func(q: Vector2) -> float: return height(q.x, q.y), [], true)
		if why == str(Breakwall.cfg.words.short) or why == str(Breakwall.cfg.words.land) or why == str(Breakwall.cfg.words.deep):
			note = why
			if game_ui:
				game_ui.toast(why)
		else:
			wall_pts.append(_hover)
			wall_why = wall_check(wall_pts)
			_wall_tint_make()
			note = str(Breakwall.cfg.words.preview) % [Breakwall.length(wall_pts), int(Breakwall.cost(Breakwall.length(wall_pts)).stone), wall_why if wall_why != "" else str(Breakwall.cfg.words.next)]
		wall_ms = Time.get_ticks_msec() - t0
	_draw_preview()
	_status()


## L4: Enter or a right-click: build the wall as drawn, if it may be built.
func wall_finish() -> bool:
	if tool != "place" or place_kind != "breakwall" or wall_pts.is_empty():
		return false
	if wall_pts.size() < 2:
		wall_pts = []
		_draw_preview()
		return true
	var why := wall_check(wall_pts)
	if why != "":
		note = why
		if game_ui:
			game_ui.toast(why)
		_status()
		return true
	var tid := owner_town(wall_pts[0], true) if Play.on else 0
	var len := Breakwall.length(wall_pts)
	var c := Breakwall.cost(len)
	var placed := {"kind": "breakwall", "at": wall_pts[0], "y": 0.0, "pts": wall_pts.duplicate(), "town": tid, "level": 1}
	if Play.on:
		var b := Towns.book(tid)
		if Origins.on:
			Origins.spend(b, int(c.stone))
		b.stock["stone"] = int(b.stock.get("stone", 0)) - int(c.stone)
		Records.note(int(b.id), "stone", "building", int(c.stone))
		placed["paid"] = c.duplicate()
	services.append(placed)
	_save_services()
	_pier_sig = "-"
	_sync_pier_blocks()
	wall_pts = []
	wall_tint = []
	note = str(Breakwall.cfg.words.built) % [len, int(c.stone)]
	for e in breakwalls().all():                              # G5: who can get on to it
		if e[0] == placed:
			note += " " + breakwalls().words(e[1])
	if game_ui:
		game_ui.toast(note)
	if Households.on:
		refresh(false)                                         # boats plan their courses round it
	else:
		services_changed()
	return true


## W1: which squares of water near the wall being drawn would be calmer with it than without.
func _wall_tint_make() -> void:
	wall_tint = []
	if not Calm.on() or wall_pts.size() < 2:
		return
	var t0 := Time.get_ticks_msec()
	var C: Dictionary = Calm.cfg
	var shapes := Breakwall.shapes(wall_pts, 0.5)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in wall_pts:
		lo = lo.min(q)
		hi = hi.max(q)
	lo -= Vector2.ONE * float(C.tint_m)
	hi += Vector2.ONE * float(C.tint_m)
	var cell := float(C.tint_cell)
	var rank := {"open": 0, "half": 1, "calm": 2}
	var x := lo.x
	while x <= hi.x:
		var y := lo.y
		while y <= hi.y:
			var q := Vector2(x, y)
			if height(q.x, q.y) < -0.3 and Breakwall.dist(wall_pts, q) <= float(C.tint_m) and Breakwall.dist(wall_pts, q) > 3.0:
				var now := calm_at(q)
				var then := Calm.band(Calm.open_share(q, func(p: Vector2) -> bool: return calm_blocked(p, shapes)))
				if int(rank[then]) > int(rank[now]):
					wall_tint.append([q, then])
			y += cell
		x += cell
	wall_tint_ms = Time.get_ticks_msec() - t0


## L4: Backspace takes the last corner back; Esc gives the wall up.
func wall_undo() -> bool:
	if tool != "place" or place_kind != "breakwall" or wall_pts.is_empty():
		return false
	wall_pts.pop_back()
	wall_why = wall_check(wall_pts) if wall_pts.size() >= 2 else ""
	_wall_tint_make()                                         # E1: the calmer water is that of the wall as it is now
	_draw_preview()
	_status()
	return true


func wall_again() -> bool:
	if tool != "place" or place_kind != "breakwall" or wall_pts.is_empty():
		return false
	wall_pts = []
	wall_tint = []
	note = "Gave the breakwall up. " + str(Breakwall.cfg.words.first)
	_draw_preview()
	_status()
	return true


## L4: the wall being drawn, white where it may go and red where it may not, and the run to the pointer.
func _wall_preview(mb: MeshBuilder) -> void:
	Breakwall.ready()
	if _hover_ok and wall_pts.is_empty():
		_dot(mb, _hover, 0.9, Color(1, 1, 1, 0.9) if wall_start(_hover) != null else Color(0.95, 0.2, 0.12, 0.9))
		note = str(Breakwall.cfg.words.first) if wall_start(_hover) != null else str(Breakwall.cfg.words.start)
	var pts := wall_pts.duplicate()
	if _hover_ok and not pts.is_empty():
		pts.append(_hover)
	var lift := float(Breakwall.cfg.above_water) + 0.15
	var good := wall_why == ""
	for k in range(pts.size() - 1):
		var col := Color(1, 1, 1, 0.9) if (good and k < wall_pts.size() - 1) or (k == pts.size() - 2 and not _hover_ok) else Color(1, 1, 1, 0.55)
		if not good and k < wall_pts.size() - 1:
			col = Color(0.95, 0.2, 0.12, 0.9)
		for sh in Breakwall.shapes([pts[k], pts[k + 1]]):
			for e in 4:
				var a: Vector2 = sh[e]
				var b: Vector2 = sh[(e + 1) % 4]
				var nn := (b - a).orthogonal().normalized() * 0.15
				mb.quad("preview", Vector3(a.x - nn.x, lift, a.y - nn.y), Vector3(a.x + nn.x, lift, a.y + nn.y), Vector3(b.x + nn.x, lift, b.y + nn.y), Vector3(b.x - nn.x, lift, b.y - nn.y), Vector3.UP, col)
	if pts.size() > 1:                                        # G5: the slope to its land end, or why there is none
		var way := breakwalls().look(PackedVector2Array(pts))
		var line: PackedVector2Array = way.get("line", PackedVector2Array())
		if not line.is_empty() and float(way.from) > 0.3:
			for sh in Breakwall.shapes([line[0], line[1]], -0.6):
				for e in [0, 2, 3]:
					var a: Vector2 = sh[e]
					var b: Vector2 = sh[(e + 1) % 4]
					var nn := (b - a).orthogonal().normalized() * 0.12
					var ya := BreakwallWay.height_at(way, BreakwallWay.along(line, a)[0]) + 0.15
					var yb := BreakwallWay.height_at(way, BreakwallWay.along(line, b)[0]) + 0.15
					mb.quad("preview", Vector3(a.x - nn.x, ya, a.y - nn.y), Vector3(a.x + nn.x, ya, a.y + nn.y), Vector3(b.x + nn.x, yb, b.y + nn.y), Vector3(b.x - nn.x, yb, b.y - nn.y), Vector3.UP, Color(1, 1, 1, 0.7))
		if way.is_empty() and good and (pts[-1] as Vector2).distance_to(pts[-2]) >= float(Breakwall.cfg.least_run) and not breakwalls().waits():
			note = "Breakwall: %.0f m. %s" % [Breakwall.length(pts), breakwalls().words(way)]
	if Calm.on() and not wall_tint.is_empty():                # W1: the water the wall would make calmer, tinted
		var tc: Array = Calm.cfg.tint
		var half := float(Calm.cfg.tint_cell) * 0.5
		for c in wall_tint:
			var q: Vector2 = c[0]
			var col := Color(tc[0], tc[1], tc[2], float(tc[3]) * (1.0 if str(c[1]) == "calm" else 0.55))
			mb.quad("preview", Vector3(q.x - half, 0.12, q.y - half), Vector3(q.x + half, 0.12, q.y - half), Vector3(q.x + half, 0.12, q.y + half), Vector3(q.x - half, 0.12, q.y + half), Vector3.UP, col)
	if game_ui and game_ui.strip_hint:
		game_ui.strip_hint.text = tool_hint()


func pier_again() -> bool:
	if tool != "place" or place_kind != "pier" or pier_pts.is_empty():
		return false
	pier_pts = []
	pier_keep = true
	note = "Started again. " + str(Piers.cfg.words.first)
	_draw_preview()
	_status()
	return true


func _pier_click() -> void:
	if not Piers.on:
		note = "The Pier tool is switched off (Test tools)."
		_status()
		return
	if pier_pts.is_empty():
		var start := pier_plan(_hover, _hover)
		if not start.has("at"):
			note = str(start.why)
			pier_keep = true
			if game_ui:
				game_ui.toast(note)
		else:
			pier_pts = [_hover]
			pier_keep = false
			note = "Now click how far out it goes."
	else:
		var why := place_pier(pier_plan(pier_pts[0], _hover))
		pier_pts = []
		pier_keep = true
		note = why if why != "" else "Built a pier."
		if why != "" and game_ui:
			game_ui.toast(why)
	_draw_preview()
	_status()


## The pier being drawn: its deck outline over the water, white if it may be built and red if not, and
## its length and price in words.
func _pier_preview(mb: MeshBuilder) -> void:
	Piers.ready()
	if _hover_ok and pier_pts.is_empty():
		_dot(mb, _hover, 0.9, Color(1, 1, 1, 0.9))
		if not pier_keep:
			note = str(Piers.cfg.words.first)
	elif _hover_ok:
		var plan := pier_plan(pier_pts[0], _hover)
		if plan.has("at"):
			var good := str(plan.why) == ""
			var col := Color(1, 1, 1, 0.9) if good else Color(0.95, 0.2, 0.12, 0.9)
			var lift := float(harbour_cfg().deck_above_water) + 0.15
			for sh in Piers.shapes({"at": plan.at, "dir": plan.dir, "walk": int(plan.n) * Piers.unit(), "len": float(plan.len)}):
				for k in 4:
					var a: Vector2 = sh[k]
					var b: Vector2 = sh[(k + 1) % 4]
					var nn := (b - a).orthogonal().normalized() * 0.15
					mb.quad("preview", Vector3(a.x - nn.x, lift, a.y - nn.y), Vector3(a.x + nn.x, lift, a.y + nn.y), Vector3(b.x + nn.x, lift, b.y + nn.y), Vector3(b.x - nn.x, lift, b.y - nn.y), Vector3.UP, col)
			var end_q: Vector2 = (plan.at as Vector2) + (plan.dir as Vector2) * (float(plan.len) + float(harbour_cfg().berths.off))
			var end_deep := -height(end_q.x, end_q.y)
			var who := "a gozzo only"
			Routes.ready()
			if end_deep >= Routes.depth_need("leudo"):
				who = "any boat"
			elif end_deep >= Routes.depth_need("tartana"):
				who = "a tartana"
			var deep_words := (" The water at its end is %s m deep: %s can lie there." % [Routes._m(maxf(0.0, end_deep)), who]) if berths_on and land == "island" else ""
			if good and HarbourMaster.on() and land == "island":  # M1: how many boats could tie up to it
				deep_words += " " + moorings().room_words({"id": "new", "town": Towns.active, "line": {"at": plan.at, "dir": plan.dir, "walk": int(plan.n) * Piers.unit(), "len": float(plan.len)}, "sides": [1.0, -1.0]})
			note = ("Pier: %.1f m. Click to build: %s.%s" % [float(plan.len), Piers.price(plan.cost), deep_words]) if good else ("Pier: %.1f m (%s). %s" % [float(plan.len), Piers.price(plan.cost), str(plan.why)])
		else:
			note = str(plan.why)
	if game_ui and game_ui.strip_hint:
		game_ui.strip_hint.text = tool_hint()
	_status()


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


func _piazzetta_preview(mb: MeshBuilder) -> void:
	_piazzetta_draw(mb)
	if game_ui and game_ui.strip_hint:                        # B5: the panel's words follow the pointer
		game_ui.strip_hint.text = tool_hint()


func _piazzetta_draw(mb: MeshBuilder) -> void:
	for q in pz_pts:
		_dot(mb, q, 0.8, Color(1.0, 0.85, 0.2, 0.95))
	if not _hover_ok or pz_pts.is_empty():
		if _hover_ok:
			_dot(mb, _hover, 0.9, Color(1, 1, 1, 0.9))
			if not pz_keep:                                     # B5: the last answer (built, refused, started again) stays until the next click
				note = "Piazzetta: click one corner."
		return
	if pz_pts.size() == 1:
		var side := PackedVector2Array([pz_pts[0], _hover])
		_ribbon(mb, side, 0.25, 0.15, Color(1, 1, 1, 0.8))
		note = "Piazzetta: %.0f m. Click the other end of this side." % (pz_pts[0] as Vector2).distance_to(_hover)
		return
	var poly := piazzetta_rect(pz_pts[0], pz_pts[1], _hover)
	if poly.size() != 4:
		return
	var plan := piazzetta_plan(poly)
	var good := str(plan.why) == ""
	var col := Color(1, 1, 1, 0.85) if good else Color(0.95, 0.2, 0.12, 0.9)
	var ring := poly.duplicate()
	ring.append(poly[0])
	_ribbon(mb, ring, 0.25, 0.15, col)
	note = ("Piazzetta: %.0f by %.0f m (%d m²). Click to build: %s." % [poly[0].distance_to(poly[1]), poly[1].distance_to(poly[2]), int(round(float(plan.get("area", 0.0)))), PlotField.piazzetta_price(plan)]) if good else str(plan.why)
	_status()


## The paving of a town's piazza for one look (W1): the town paving shader with that look's
## textures. `apron` = the copy for the well model's own apron, which keeps its baked shading.
func _paving_mat(lvl: int, apron: bool) -> ShaderMaterial:
	var key := "piazza_%d_%s" % [lvl, "a" if apron else "p"]
	if not mats.has(key):
		var L: Dictionary = Towns.cfg.levels[lvl - 1]
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/ground.gdshader")
		m.set_shader_parameter("col_tex", load(L.c))
		m.set_shader_parameter("nrm_tex", load(L.n))
		m.set_shader_parameter("hgt_tex", load(L.h))
		m.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
		m.set_shader_parameter("tex_scale", 1.0 / float(L.tile_m))
		m.set_shader_parameter("tint", Color(L.tint[0], L.tint[1], L.tint[2]))
		m.set_shader_parameter("calm_col", Color(L.calm[0], L.calm[1], L.calm[2]))
		m.set_shader_parameter("contrast", float(L.contrast))
		m.set_shader_parameter("parallax_depth", float(L.depth))
		m.set_shader_parameter("vertex_shade", 1.0)
		if paving_hook.is_valid():
			paving_hook.call(m)                                 # main.gd sets the parallax mode and keeps it in step
		mats[key] = m
	return mats[key]


## PL3: the piazza's floor: the new slabs or cobbles (data/piazza_look.json floors) when the new
## stonework is on, the old picture otherwise. kind "cobbles" = the step treads.
func _floor_mat(lvl: int, apron: bool, kind := "", tread := false, s: Dictionary = {}) -> ShaderMaterial:
	StoneWall.ready()
	if not StoneWall.on:
		return _paving_mat(lvl, apron)
	var k := kind if kind != "" else StoneWall.floor_kind
	var own: bool = StoneWall.wear_on and not tread and not apron and not s.is_empty()   # PL4: a floor with worn tracks is that piazza's own
	var key := "floor_%d_%s%s%s" % [lvl, k, "_t" if tread else "", "_a" if apron else ""]
	var town_stone := Color(0, 0, 0, 0)
	if not s.is_empty():                                        # PL5: the floor takes a share of its island's stone colour
		var isle := isle_name(s.at)
		key += "_" + isle
		town_stone = Origins.colour(Origins.of_island(isle))
		town_stone.a = 1.0
	if own:
		key += "_%d" % hash([snappedf(s.at.x, 0.01), snappedf(s.at.y, 0.01)])
	if not mats.has(key):
		var m := StoneWall.floor_material(lvl, k, tread, town_stone, own)
		if paving_hook.is_valid():
			paving_hook.call(m)
		mats[key] = m
	if own:
		floor_worn[key] = s
		_floor_tracks(mats[key], s)
	return mats[key]


## S2: the floors' materials are made again (the switch, or new numbers).
func stone_floors_reset() -> void:
	BreakwallStone.reset()
	quays().forget()
	for k in walls_laid:
		walls_laid[k][0].free()
	walls_laid = {}
	for k in ramps_laid:
		ramps_laid[k][1].free()
	ramps_laid = {}
	for k in mats.keys():
		if str(k).begins_with("floor_"):
			mats.erase(k)
	floor_worn = {}


var floor_worn := {}                        # PL4: floor material key -> the piazza it belongs to (its worn tracks follow the lanes)


## PL4: where people come onto a piazza: the head of its flight of steps and every place a lane crosses
## or ends at its edge. For the worn tracks; drawing only.
func piazza_gates(s: Dictionary) -> Array:
	var at: Vector2 = s.at
	var out := []
	var fi := services.find(s)
	if pad_flights.has(fi):
		out.append(pad_flights[fi].top)
	var found := []
	for p in plots.paths:
		var pts: Array = p.pts
		var n := pts.size()
		for i in n:
			var a: Vector2 = pts[i]
			var ina := Towns.on_piazza(at, a)
			if i + 1 < n or (bool(p.closed) and n > 2):
				var b: Vector2 = pts[(i + 1) % n]
				if ina != Towns.on_piazza(at, b):
					var lo := a if ina else b                   # lo is on the piazza, hi is off it
					var hi := b if ina else a
					for it in 10:
						var mid := (lo + hi) * 0.5
						if Towns.on_piazza(at, mid):
							lo = mid
						else:
							hi = mid
					found.append(lo)
			if (i == 0 or i == n - 1) and not bool(p.closed) and not ina and Towns.on_piazza(at, a, 1.5):
				found.append(a)
	for g in found:
		var near := false
		for o in out:
			if (o as Vector2).distance_to(g) < 2.0:
				near = true
		if not near:
			out.append(g)
	return out.slice(0, int(StoneWall.cfg.wear.tracks_most))


func _floor_tracks(m: ShaderMaterial, s: Dictionary) -> void:
	var arr := PackedVector4Array()
	var at: Vector2 = s.at
	for g in piazza_gates(s):
		arr.append(Vector4(g.x, g.y, at.x, at.y))
	m.set_shader_parameter("track_n", arr.size())
	while arr.size() < 6:
		arr.append(Vector4.ZERO)
	m.set_shader_parameter("tracks", arr)


## PL4: lanes changed: every piazza's worn tracks follow them.
func floor_tracks_refresh() -> void:
	for key in floor_worn.keys():
		if services.has(floor_worn[key]) and mats.has(key):
			_floor_tracks(mats[key], floor_worn[key])
		else:
			floor_worn.erase(key)


## L1: the levelled piazza's stonework: a kerb ring round the paving, a retaining wall where
## the land falls away or was cut into, an apron where the difference is small, and a flight of
## steps down the steepest drop.
func _draw_pad(pm: MeshBuilder, s: Dictionary, off: Vector3, root: Node3D = null) -> void:
	var C: Dictionary = Levelling.cfg
	var at: Vector2 = s.at
	var y := float(s.pad_y)
	var R := Levelling.radius(at)
	var margin := float(C.margin)
	var segs := 48
	var stone := Color(0.93, 0.9, 0.86)
	var two := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
		pm.quad("rubble", a - off, b - off, c - off, d - off, n, col)
		pm.quad("rubble", d - off, c - off, b - off, a - off, -n, col)   # issue 1: the back face faces the other way (it was lit from behind and shone like the sea)
	StoneWall.ready()
	var new_look: bool = StoneWall.on and root != null         # PL1: walls and kerb of separate stones (data/piazza_look.json)
	var back := StoneWall.backing() if new_look else Color.WHITE
	var rim_pt := PackedVector2Array()                         # PL1: the rim's corners, the ground outside each, and what stands on each stretch
	var rim_g := PackedFloat32Array()
	var rim_kind := PackedInt32Array()                         # 0 = apron, 1 = a wall down to the land, 2 = a wall up to the cut hill
	pad_flights.erase(services.find(s))
	var rise_walls := {}                                       # issue 1: the segments with a wall up to the cut hill (for --cutcheck)
	pad_walls[services.find(s)] = {"segs": segs, "R": R, "rise": rise_walls, "at": at}
	for k in segs:                                            # paving under the well's own apron, where the hill was cut away
		var c0 := Vector2(cos(TAU * k / segs), sin(TAU * k / segs)) * 2.75
		var c1 := Vector2(cos(TAU * (k + 1) / segs), sin(TAU * (k + 1) / segs)) * 2.75
		pm.tri("piazza", _v3(at, y + 0.02) - off, _v3(at + c1, y + 0.02) - off, _v3(at + c0, y + 0.02) - off, Vector3.UP)
		pm.tri("piazza", _v3(at, y + 0.02) - off, _v3(at + c0, y + 0.02) - off, _v3(at + c1, y + 0.02) - off, Vector3.UP)
	for k in segs:
		var a0 := TAU * k / segs
		var a1 := TAU * (k + 1) / segs
		var d0 := Vector2(cos(a0), sin(a0))
		var d1 := Vector2(cos(a1), sin(a1))
		var dm := ((d0 + d1) * 0.5).normalized()
		var R0 := Towns.rim(at, a0) + margin                    # follow-on B: the edge in each direction
		var R1 := Towns.rim(at, a1) + margin
		var ri0 := R0 - margin - 0.25
		var ri1 := R1 - margin - 0.25
		var g0 := height_raw(at.x + d0.x * (R0 + 0.3), at.y + d0.y * (R0 + 0.3))
		var g1 := height_raw(at.x + d1.x * (R1 + 0.3), at.y + d1.y * (R1 + 0.3))
		if new_look:                                            # PL1: the paving runs out to the cap stones
			pm.quad("piazza", _v3(at + d1 * R1, y + 0.05) - off, _v3(at + d0 * R0, y + 0.05) - off, _v3(at + d0 * ri0, y + 0.05) - off, _v3(at + d1 * ri1, y + 0.05) - off, Vector3.UP, Color(0.88, 0.86, 0.83))
			two.call(_v3(at + d0 * ri0, y + 0.04), _v3(at + d1 * ri1, y + 0.04), _v3(at + d1 * R1, y + 0.04), _v3(at + d0 * R0, y + 0.04), Vector3.UP, back)
		else:
			two.call(_v3(at + d0 * ri0, y + 0.05), _v3(at + d1 * ri1, y + 0.05), _v3(at + d1 * R1, y + 0.05), _v3(at + d0 * R0, y + 0.05), Vector3.UP, stone)   # the kerb ring
		var drop := y - minf(g0, g1)
		var rise := maxf(g0, g1) - y
		rim_pt.append(at + d0 * R0)
		rim_g.append(g0)
		if drop > rise and Levelling.wants_wall(drop):          # the land falls away: a wall down to it (issue 1: only where it falls, not where it rises)
			rim_kind.append(1)
			two.call(_v3(at + d0 * R0, g0 - 0.4), _v3(at + d1 * R1, g1 - 0.4), _v3(at + d1 * R1, y + 0.05), _v3(at + d0 * R0, y + 0.05), Vector3(dm.x, 0, dm.y), back)
		elif Levelling.wants_wall(rise):                        # cut into the hill: a wall up to the land
			rim_kind.append(2)
			rise_walls[k] = true
			var t := float(C.wall_thick)
			two.call(_v3(at + d0 * R0, y), _v3(at + d1 * R1, y), _v3(at + d1 * R1, g1 + 0.12), _v3(at + d0 * R0, g0 + 0.12), Vector3(-dm.x, 0, -dm.y), back)
			two.call(_v3(at + d0 * R0, g0 + 0.12), _v3(at + d1 * R1, g1 + 0.12), _v3(at + d1 * (R1 + t), g1 + 0.12), _v3(at + d0 * (R0 + t), g0 + 0.12), Vector3.UP, back if new_look else stone)
			var b0 := at + d0 * (R0 + t + 1.6)                      # a stony bank behind the wall covers the edge of the cut
			var b1 := at + d1 * (R1 + t + 1.6)
			two.call(_v3(at + d0 * (R0 + t), g0 + 0.12), _v3(at + d1 * (R1 + t), g1 + 0.12), _v3(b1, height_raw(b1.x, b1.y) - 0.05), _v3(b0, height_raw(b0.x, b0.y) - 0.05), Vector3.UP, Color(0.72, 0.69, 0.64))
		else:                                                    # nearly level: an apron melts into the ground
			rim_kind.append(0)
			var e0 := height_raw(at.x + d0.x * (R0 + 1.4), at.y + d0.y * (R0 + 1.4)) - 0.03
			var e1 := height_raw(at.x + d1.x * (R1 + 1.4), at.y + d1.y * (R1 + 1.4)) - 0.03
			two.call(_v3(at + d0 * R0, y + 0.05), _v3(at + d1 * R1, y + 0.05), _v3(at + d1 * (R1 + 1.4), e1), _v3(at + d0 * (R0 + 1.4), e0), Vector3.UP, Color(0.8, 0.77, 0.72))
	var flights := []                                          # v1.165: down where a lane arrives at a corner, if the drop there wants steps; else down the steepest side
	for st in pad_stairs(s):                                   # (G1: one list of them, so that people walk on what is drawn)
		flights.append([st[2], st[3], st[4]])                    # [the top, the way down, how many steps (PL2)]
	for fl in flights:
		var top: Vector2 = fl[0]
		var out: Vector2 = fl[1]
		var side := Vector2(-out.y, out.x) * float(C.step_width) * 0.5
		for i in range(1, int(fl[2]) + 1):
			var ty := y + 0.05 - i * float(C.step_rise)
			var f0 := top + out * ((i - 1) * float(C.step_tread))
			var f1 := top + out * (i * float(C.step_tread))
			two.call(_v3(f0 - side, ty + float(C.step_rise)), _v3(f0 + side, ty + float(C.step_rise)), _v3(f0 + side, ty), _v3(f0 - side, ty), Vector3(out.x, 0, out.y), back if new_look else Color(0.8, 0.78, 0.74))
			if new_look:                                         # PL2: a cobbled tread behind the row of block stones
				pm.quad("tread", _v3(f1 - side, ty) - off, _v3(f1 + side, ty) - off, _v3(f0 + side, ty) - off, _v3(f0 - side, ty) - off, Vector3.UP, Color(0.9, 0.88, 0.85))
				pm.quad("tread", _v3(f0 - side, ty) - off, _v3(f0 + side, ty) - off, _v3(f1 + side, ty) - off, _v3(f1 - side, ty) - off, Vector3.UP, Color(0.9, 0.88, 0.85))
			else:
				two.call(_v3(f0 - side, ty), _v3(f0 + side, ty), _v3(f1 + side, ty), _v3(f1 - side, ty), Vector3.UP, stone)
			var gy := quays().land_y(f1)
			for sd in [-1.0, 1.0]:                                # cheeks, so the flight is solid from the side
				two.call(_v3(f0 + side * sd, gy - 0.4), _v3(f1 + side * sd, gy - 0.4), _v3(f1 + side * sd, ty), _v3(f0 + side * sd, ty + float(C.step_rise)), Vector3(side.x * sd, 0, side.y * sd).normalized(), back)
		if not pad_flights.has(services.find(s)):
			pad_flights[services.find(s)] = {"out": out, "count": int(fl[2]), "y": y + 0.05, "r": (top - at).dot(out), "top": top}
	if new_look:
		_pad_stones(s, root, off, rim_pt, rim_g, rim_kind, flights)


## PL1: the levelled piazza's walls and kerb as separate stones (scripts/stone_wall.gd): a wall down to the
## land where it falls away, a wall up to the cut hill, and a row of cap stones right round the rim.
## rim_pt = the rim's corners in order, rim_g = the ground outside each, rim_kind = what stands on the
## stretch from each corner to the next (0 apron, 1 wall down, 2 wall up); flights = [[top, out] ...].
func _pad_stones(s: Dictionary, root: Node3D, off: Vector3, rim_pt: PackedVector2Array, rim_g: PackedFloat32Array, rim_kind: PackedInt32Array, flights: Array) -> void:
	var C: Dictionary = Levelling.cfg
	var at: Vector2 = s.at
	var y := float(s.pad_y)
	var n := rim_pt.size()
	var sw := StoneWall.new(hash([snappedf(at.x, 0.01), snappedf(at.y, 0.01)]))
	var foot: LaneStone.Foot = null
	if StoneRun.on("stone"):                                    # S2: rows at the heights the lanes' walls use too, and dirt at the foot
		sw.datum = y + 0.05
		foot = LaneStone.Foot.new(func(p: Vector2) -> float: return height_raw(p.x, p.y))
	var tint := StoneWall.tint(Origins.colour(Origins.of_island(isle_name(at))))
	var half := float(C.step_width) * 0.5 - 0.1
	var opens := []                                             # W2: where a ramp's way comes in
	var J := ramp_joins()
	for k in J:
		if not J[k].is_empty() and str(J[k].kind) == "piazza" and (J[k].end.of as Vector2).distance_to(at) < 0.5:
			opens.append(J[k].end.at)
	var skip := func(p: Vector2) -> bool:                       # no cap stones across the head of a flight of steps
		for o: Vector2 in opens:
			if p.distance_to(o) < float(RampJoin.cfg().half) - 0.05:
				return true
		for fl in flights:
			if p.distance_to(fl[0]) < half:
				return true
		return false
	var runs := func(want: Callable) -> Array:                  # the stretches of the rim that `want`, each as a list of corner numbers
		var out := []
		var start := -1
		for k in n:
			if not want.call(rim_kind[k]):
				start = k
				break
		if start < 0:
			var all := []
			for k in n + 1:
				all.append(k % n)
			return [all]
		var cur := []
		for j in n:
			var k := (start + 1 + j) % n
			if want.call(rim_kind[k]):
				if cur.is_empty():
					cur.append(k)
				cur.append((k + 1) % n)
			elif not cur.is_empty():
				out.append(cur)
				cur = []
		if not cur.is_empty():
			out.append(cur)
		return out
	for run in runs.call(func(kd: int) -> bool: return kd == 1):     # walls down to the land
		var line := PackedVector2Array()
		var bot := PackedFloat32Array()
		var top := PackedFloat32Array()
		for k in run:
			line.append(rim_pt[k])
			bot.append(rim_g[k] - 0.4)
			top.append(y + 0.05)
		sw.wall(line, bot, top, 1.0, tint, false)
		if foot != null:
			foot.along(line, 1.0)
	if StoneWall.wear_on and foot == null:                      # PL4: a few loose stones at the wall's foot
		var LS: Dictionary = StoneWall.cfg.wear.loose
		var lrng := RandomNumberGenerator.new()
		lrng.seed = hash([snappedf(at.x, 0.01), snappedf(at.y, 0.01), 43])
		var li := 0
		for k in n:
			if rim_kind[k] != 1:
				continue
			var a: Vector2 = rim_pt[k]
			var b: Vector2 = rim_pt[(k + 1) % n]
			var want := a.distance_to(b) * float(LS.wall_per_m)
			var cnt := int(want) + (1 if lrng.randf() < want - int(want) else 0)
			for c in cnt:
				var p := a.lerp(b, lrng.randf())
				p += (p - at).normalized() * lrng.randf_range(0.25, float(LS.wall_out))
				var size := lrng.randf_range(float(LS.size[0]), float(LS.size[1]))
				li += 1
				if not skip.call(p - (p - at).normalized() * 0.5) and absf(height_raw(p.x, p.y) - rim_g[k]) < 0.6:
					sw.loose(Vector3(p.x, height_raw(p.x, p.y), p.y), size, tint, li)
	for run in runs.call(func(kd: int) -> bool: return kd != 2):     # the kerb: cap stones wherever no wall stands up
		var line := PackedVector2Array()
		var top := PackedFloat32Array()
		for k in run:
			line.append(rim_pt[k])
			top.append(y + 0.05)
		sw.caps(line, top, 1.0, tint, 0.0, skip)
	for run in runs.call(func(kd: int) -> bool: return kd == 2):     # walls up to the cut hill, facing the piazza
		var line := PackedVector2Array()
		var bot := PackedFloat32Array()
		var top := PackedFloat32Array()
		for k in run:
			line.append(rim_pt[k])
			bot.append(y)
			top.append(rim_g[k] + 0.12)
		sw.wall(line, bot, top, -1.0, tint, true, float(C.wall_thick) + 0.12, Callable(), 0.4)
	var PS: Dictionary = StoneWall.cfg.steps                    # PL2: the flights: a row of block stones along each step's front edge, and stone sides
	var rise := float(C.step_rise)
	var tread := float(C.step_tread)
	for fi in flights.size():
		var ftop: Vector2 = flights[fi][0]
		var fout: Vector2 = flights[fi][1]
		var steps := int(flights[fi][2]) if (flights[fi] as Array).size() > 2 else 0
		var fside := Vector2(-fout.y, fout.x) * float(C.step_width) * 0.5
		for j in steps:
			var edge: Vector2 = ftop + fout * (j * tread)
			sw.row(edge - fside, edge + fside, y + 0.05 - j * rise + float(PS.block_lift), fout, tint, float(PS.block_depth), rise + float(PS.block_lift) + float(PS.sink), PS.block_length, [PS.uneven_depth, PS.uneven_level], fi * 100 + j, float(PS.block_proud))
		for sd in [-1.0, 1.0]:
			var line := PackedVector2Array()
			var bot := PackedFloat32Array()
			var top := PackedFloat32Array()
			for j in steps + 1:
				var p: Vector2 = ftop + fout * (j * tread) + fside * sd
				line.append(p)
				top.append(y + 0.05 - j * rise + float(PS.cheek_rise))
				bot.append(minf(height_raw(p.x, p.y) - 0.4, y - j * rise - 0.3))
			sw.wall(line, bot, top, -sd, tint, true, float(PS.cheek_cap_depth), Callable(), 0.5)
	if foot != null:
		foot.commit(root, sw, tint, off)
	sw.commit(root, off)


static var face_on := true                  # R8 (v1.180): a placed building beside a lane turns its door to it; off (flag --noface) = as before
var place_face := NAN                       # R8: the facing place_spot last worked out (radians), or NAN
var _face_spot := Vector2.INF
var place_turn := 0                         # issue 14: quarter turns for the next building placed (R / T)
var dry_dir := Vector2.ZERO                 # H3: the way a dockhouse on a pier would run, from the last dry run
var dry_at := Vector2.ZERO                  # issue 14: where the last dry run of place_service put the thing
var _ghost := {}                            # issue 14: {"kind", "at", "turn", "why", "hover"} for the place tool's preview
# Adam's bug 2 (v1.152): the Test tools switches' buttons are members, so each switch's handler can update its own
# label (as locals they were captured by the handler while still empty, and the label update crashed).
var lanes_btn: Button
var routes_btn: Button
var sroutes_btn: Button
var legs_btn: Button
var ft_btn: Button
var lim_btn: Button
var carry_btn: Button
var lux_btn: Button
var haul_btn: Button
var stone_btn: Button
var look_btn: Button
var wb_btn: Button
var chart_btn: Button
var docks_btn: Button
var rec_btn: Button
var cargo_btn: Button
var courses_btn: Button
var up_btn: Button
var wl_btn: Button
var lime_btn: Button
var smoke_btn: Button
var works_btn: Button
var press_btn: Button
var boats_btn: Button
var isl_btn: Button
var nat_btn: Button
var psz_btn: Button
var pad_btn: Button
var top_btn: Button
var needs_btn: Button
var mat_btn: Button
var lanes_plain := false                    # follow-on C: Test tools, every lane cobbled as before (flag --plainlanes)
var surf_btn: Button
var track_view: TrackView                   # plan T3: a tracked good's marks and lines
var live_view: LiveView                     # L5
var track_tick := 0                         # goes up when the town's day was worked out again
var movers: MoversView                      # follow-on D: placeholder movers (Menu: Movers)
var map_icon_query := Callable()            # overnight 5: (screen spot) -> the name of the map icon there (main.gd)
var _layers_v := -1
var ch_btn: Button                          # members, not locals: a local is copied into its handler before it is set (v1.196 fix)
var co_btn: Button
var lr_btn: Button
var gozzo_btn: Button
var pz_btn: Button
var pzs_btn: Button
var bk_btn: Button
var pzt_btn: Button
var sw_btn: Button
var ml_btn: Button
var cr_btn: Button
var pier_btn: Button
var berth_btn: Button
var dockhouse_btn: Button
var door_btn: Button
var cap_btn: Button
var shape_btn: Button                       # follow-on B: Test tools, the piazza's shape (a member, so its handler can reach it)
var pzl_btn: Button                         # piazza look run: stonework new / old
var pzf_btn: Button                         # piazza look run: the floor, slabs or cobbles
var pzw_btn: Button                         # piazza look run: the wall's style
var pad_walls := {}                         # issue 1: service index -> {"segs", "R", "rise": {segment: true}} from _draw_pad


## Issue 1 (--cutcheck): every cell of ground cut away round a levelled piazza must be covered:
## inside the kerb by the paving, outside it by a wall up to the hill (and its bank) within a metre.
## Returns [cut cells looked at, cells with nothing over them, a few of them as text].
func cut_check() -> Array:
	var mr := maps_rect()
	var cells_x := int(mr.size.x / CUT_CELL)
	var cells_z := int(mr.size.y / CUT_CELL)
	var seen := 0
	var bad := 0
	var where := []
	for i in services.size():
		var s: Dictionary = services[i]
		if not (Towns.has_piazza(str(s.kind)) and s.has("pad_y")):
			continue
		var at: Vector2 = s.at
		var W: Dictionary = pad_walls.get(i, {})
		var R := float(W.get("R", Levelling.radius(at)))
		var reach := R + float(Levelling.cfg.wall_thick) + 1.6 + 1.0
		var m0 := map_spot(at)
		var sh: Vector2 = m0 - at
		for iz in range(maxi(0, int((m0.y - reach - 4.0 - mr.position.y) / CUT_CELL)), mini(cells_z, int((m0.y + reach + 4.0 - mr.position.y) / CUT_CELL) + 1)):
			for ix in range(maxi(0, int((m0.x - reach - 4.0 - mr.position.x) / CUT_CELL)), mini(cells_x, int((m0.x + reach + 4.0 - mr.position.x) / CUT_CELL) + 1)):
				if cut[iz * cells_x + ix] == 0 or dug[iz * cells_x + ix] != 0:
					continue
				var w := Vector2((ix + 0.5) * CUT_CELL + mr.position.x, (iz + 0.5) * CUT_CELL + mr.position.y) - sh
				var d := w.distance_to(at)
				if d > R + 4.0:
					continue
				seen += 1
				var ang := fposmod(atan2(w.y - at.y, w.x - at.x), TAU)
				var k := int(ang / TAU * int(W.get("segs", 48))) % int(W.get("segs", 48))
				var walled := (W.get("rise", {}) as Dictionary).has(k)
				R = Towns.rim(at, ang) + float(Levelling.cfg.margin)    # follow-on B
				reach = R + float(Levelling.cfg.wall_thick) + 1.6 + 1.0
				if d <= R - 1.0:
					continue                                       # under the paving, away from the rim
				if d <= R - 0.05 and (walled or not Levelling.wants_wall(height_raw(w.x, w.y) - float(s.pad_y))):
					continue                                       # by the rim: fine if the hill there is low, or walled
				if d > R - 0.05 and walled and d <= reach:
					continue
				bad += 1
				if where.size() < 6:
					where.append("%.1f,%.1f (%.1f m from the well, R %.1f)" % [w.x, w.y, d, R])
	return [seen, bad, where]


## L1: the hill is not drawn where it stands above a levelled piazza (the cut on the uphill side).
func _cut_pads() -> void:
	if not Levelling.on or Levelling.pads.is_empty():
		return
	var mr := maps_rect()
	var cells_x := int(mr.size.x / CUT_CELL)
	var cells_z := int(mr.size.y / CUT_CELL)
	var kept := {}                                             # v1.274: the squares each piazza takes, worked out once for its shape
	for p in Levelling.pads:
		var at: Vector2 = p.at
		var m0 := map_spot(at)
		if is_inf(m0.x):
			continue
		var pkey := hash([p, mr, m0])
		if _pad_cells.has(pkey):
			kept[pkey] = _pad_cells[pkey]
			for c in _pad_cells[pkey]:
				cut[c] = 255
			continue
		var cells := PackedInt32Array()
		var sh: Vector2 = m0 - at
		var back := float(p.get("back", -0.05))                    # D3: behind a quay's back wall a little beyond its edge, else the ground hangs over the stones here and there
		var r := float(p.r) + back if p.has("back") else float(p.r) - 0.05
		var box := Rect2(m0 - Vector2(r, r), Vector2(r, r) * 2.0)
		if p.has("poly"):                                          # (D3: no need to look further than its outline)
			var own := Rect2(p.poly[0], Vector2.ZERO)
			for q in p.poly:
				own = own.expand(q)
			own = own.grow(maxf(back, 0.0) + CUT_CELL)
			own.position += sh
			box = box.intersection(own)
		for iz in range(maxi(0, int((box.position.y - mr.position.y) / CUT_CELL)), mini(cells_z, int((box.end.y - mr.position.y) / CUT_CELL) + 1)):
			for ix in range(maxi(0, int((box.position.x - mr.position.x) / CUT_CELL)), mini(cells_x, int((box.end.x - mr.position.x) / CUT_CELL) + 1)):
				var w := Vector2((ix + 0.5) * CUT_CELL + mr.position.x, (iz + 0.5) * CUT_CELL + mr.position.y) - sh
				var inside := w.distance_to(at) <= r
				if inside and p.has("poly"):                        # follow-on B: its own outline
					var off := PiazzaShape.edge_dist(p.poly, w)
					inside = off <= -0.05 or (off <= back and height_raw(w.x, w.y) > float(p.y) + 0.2)
				if inside and height_raw(w.x, w.y) > float(p.y) - float(p.get("cut", 0.02)):
					cut[iz * cells_x + ix] = 255
					cells.append(iz * cells_x + ix)
		kept[pkey] = cells
	_pad_cells = kept


var _pad_cells := {}


## PL4: a few small loose stones along the ragged edge of a piazza that lies on the ground.
func _edge_stones(s: Dictionary, root: Node3D, r_out: float, skm: float) -> void:
	var L: Dictionary = StoneWall.cfg.wear.loose
	var at: Vector2 = s.at
	var seed_ := hash([snappedf(at.x, 0.01), snappedf(at.y, 0.01), 41])
	var sw := StoneWall.new(seed_)
	var tint := StoneWall.tint(Origins.colour(Origins.of_island(isle_name(at))))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var gates := piazza_gates(s)
	var shaped := not Towns.shape_of(at).is_empty()
	for i in int(TAU * r_out * float(L.edge_per_m)):
		var a := rng.randf() * TAU
		var rr := Towns.rim(at, a) if shaped else r_out
		var p := at + Vector2(cos(a), sin(a)) * (rr + rng.randf_range(0.0, skm + 0.3))
		var size := rng.randf_range(float(L.size[0]), float(L.size[1]))
		var near := false
		for g in gates:
			if (g as Vector2).distance_to(p) < float(L.gap):
				near = true
		if not near:
			sw.loose(Vector3(p.x, height(p.x, p.y) if hill else 0.0, p.y), size, tint, i)
	sw.commit(root, root.position)


## A town's well at its look, and the piazza laid on the ground round it (W1).
func _draw_well(root: Node3D, s: Dictionary, lvl: int, with_well := true) -> void:
	var L: Dictionary = Towns.cfg.levels[lvl - 1]
	var todo: Array = []
	if with_well:
		var scn: PackedScene = load(L.model)
		var inst := scn.instantiate()
		root.add_child(inst)
		todo = [inst]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		todo.append_array(n.get_children())
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var mi := n as MeshInstance3D
			for i in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(i)
				if m and m.resource_name.begins_with("Paving_"):
					mi.set_surface_override_material(i, _floor_mat(lvl, true, "", false, s))
	# the piazza: rings from under the apron out to the rim, lying on the ground
	var pm := MeshBuilder.new()
	var r_out := Towns.radius_at(s.at)
	var r_in := 2.6 if with_well else 0.05                     # B1: a piazzetta is paved right across
	var rings := 8
	var segs := 40
	var edge := float(L.edge)
	var at: Vector2 = s.at
	var padded: bool = s.has("pad_y") and Levelling.on and hill
	var pt := func(k: int, j: int) -> Vector3:
		var a := TAU * (k % segs) / segs
		var t := float(j) / rings
		var r := lerpf(r_in, Towns.rim(at, a) if not Towns.shape_of(at).is_empty() else r_out, t)   # follow-on B: out to its own edge
		if j == rings and edge > 0.0 and not padded:           # a worn, uneven rim for the early looks (issue 1: a levelled piazza's rim meets its kerb)
			r += edge * (sin(a * 3.0 + at.x) * 0.5 + sin(a * 7.0 + at.y * 1.7) * 0.3 + sin(a * 13.0) * 0.2) - edge * 0.5
		var p := at + Vector2(cos(a), sin(a)) * r
		var y := (height(p.x, p.y) if hill else 0.0) + (0.065 if j > 0 else 0.0)
		if j == rings and not padded:
			y -= 0.08                                           # the rim tucks into the ground (issue 1: not on a levelled piazza, where there is no ground under it)
		return Vector3(p.x, y, p.y) - root.position
	StoneWall.ready()
	var worn: bool = StoneWall.on and StoneWall.wear_on         # PL4: dirt and weeds at the edge, and a ragged strip past it
	if worn:
		var W: Dictionary = StoneWall.cfg.wear
		var em := float(W.edge_m)
		var skm := 0.0 if padded else float(W.skirt_m)          # a levelled piazza ends at its kerb
		segs = 64
		var wp := func(k: int, j: int) -> Array:                # a point of the floor, and [how near the edge, how far across the strip]
			var a := TAU * (k % segs) / segs
			var rr := Towns.rim(at, a) if not Towns.shape_of(at).is_empty() else r_out
			var r := lerpf(r_in, maxf(r_in, rr - em), float(mini(j, rings)) / rings)
			var uv := Vector2.ZERO
			if j == rings + 1:
				r = maxf(r_in, rr - em * 0.45)
				uv = Vector2(0.55, 0.0)
			elif j == rings + 2:
				r = rr
				uv = Vector2(1.0, 0.0)
			elif j == rings + 3:
				r = rr + skm
				uv = Vector2(1.0, 1.0)
			var p := at + Vector2(cos(a), sin(a)) * r
			var lift := 0.0 if j == 0 else (0.02 if j == rings + 3 else 0.065)
			return [Vector3(p.x, (height(p.x, p.y) if hill else 0.0) + lift, p.y) - root.position, uv]
		for j in rings + (3 if skm > 0.0 else 2):
			for k in segs:
				var q1: Array = wp.call(k, j + 1)
				var q2: Array = wp.call(k + 1, j + 1)
				var q3: Array = wp.call(k + 1, j)
				var q4: Array = wp.call(k, j)
				pm.quad("piazza", q1[0], q2[0], q3[0], q4[0], Vector3.UP, Color.WHITE, [q1[1], q2[1], q3[1], q4[1]])
		if skm > 0.0:
			_edge_stones(s, root, r_out, skm)
	else:
		for j in rings:
			for k in segs:
				var shade := Color(1, 1, 1) if j < rings - 1 else Color(0.86, 0.84, 0.80)
				pm.quad("piazza", pt.call(k, j + 1), pt.call(k + 1, j + 1), pt.call(k + 1, j), pt.call(k, j), Vector3.UP, shade)
	if s.has("pad_y") and Levelling.on and hill:
		if not piazza_model(s).is_empty():
			_draw_piazza_model(root, s, lvl)
		else:
			_draw_pad(pm, s, root.position, root)
	var pmi := MeshInstance3D.new()
	pmi.name = "Piazza"
	pmi.mesh = pm.commit({"piazza": _floor_mat(lvl, false, "", false, s), "rubble": mats.get("rubble", mats.get("stone", flat_mat)), "tread": _floor_mat(lvl, false, str(StoneWall.cfg.floors.tread), true, s)})   # PL3: the new floor; step treads are always cobbles   # flat ground has no rubble stone (found by --switchtest)
	pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(pmi)


## V2: the town's clay colour as PropKit slots for a pot there ({} when the rule is off).
func pot_slots(at: Vector2) -> Dictionary:
	if not Play.on:
		return {}
	return Dressing.clay_slots(clay_colour(owner_town(at)))


## Redraw the services, the springs and the reach view after anything about them changed.
func services_changed() -> void:
	Households.ready()
	if StoneRun.on("stone") and StoneWall.on and hill and _lanes_open() != _lanes_joins:   # W2: a ramp's way opens a lane's edge
		_draw_lanes()
	var C: Dictionary = Households.cfg
	var mb := MeshBuilder.new()
	well_looks = _well_looks()
	osteria_looks = _osteria_looks()
	# v1.274: a plain building or stall that looks as it did keeps its drawing; only the ones that changed are made again
	var stocks := {}
	for st in trade.get("stalls", []):
		stocks[int(st.service)] = int(st.stock)
	var all := str(hash([Levelling.pads, hill, Palette.idx, RoofTiles.on, KilnSmoke.on(), str(mats.get("service_stone", ""))]))
	var was := _svc_kept
	_svc_kept = {}
	var keep := {}
	for si in services.size():
		var s: Dictionary = services[si]
		var plain: bool = not (s.has("site") or s.has("house") or Towns.has_piazza(str(s.kind)) or Towns.is_second(str(s.kind)) or str(s.kind) in ["breakwall", "quay"] or C.services[s.kind].has("harbour"))
		var key := ""
		if plain:
			var left := int(stocks.get(si, 0))
			key = "%s|%d|%d|%s|%s" % [all, si, (left if C.services[s.kind].get("props", []).any(func(p): return p.has("from_stock")) else (0 if left <= 0 else (1 if left < 8 else 2))), str(hash([s, building_colours(s)])), str(clay_colour(int(s.get("town", 0))))]
			if was.has(key) and not _f2_checking and is_instance_valid(was[key][0]):
				_svc_kept[key] = was[key]
				keep[was[key][0]] = true
				mb.merge(was[key][1])
				continue
		var own := MeshBuilder.new()
		var root := _draw_service(s, si, own)
		keep[root] = true
		mb.merge(own)
		if plain:
			_svc_kept[key] = [root, own]
	for c in services_node.get_children():
		if not keep.has(c):
			c.queue_free()
	kiln_smoke_update()
	# springs: a blue ring where the land has water
	var free := Color(0.25, 0.62, 1.0, 0.9)
	for q in springs():
		var used := false
		for s in services:
			used = used or (s.at as Vector2).distance_to(q) < 0.5
		if used or not charted_at(q):                          # X3: no spring marked on an uncharted island
			continue
		var cen := Vector3(q.x, (height(q.x, q.y) if hill else 0.0) + 0.25, q.y)
		for k in 16:
			var a0 := TAU * k / 16.0
			var a1 := TAU * (k + 1) / 16.0
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			mb.quad("preview", cen + d0 * 1.5, cen + d1 * 1.5, cen + d1 * 1.05, cen + d0 * 1.05, Vector3.UP, free)
		mb.box("preview", cen, Vector3(0.5, 0.12, 0.5), Basis(Vector3.UP, PI / 4), free)
	var stone_mat: Material = mats.get("stone", flat_mat)
	if not mats.has("hut_roof"):
		var hr := StandardMaterial3D.new()
		hr.vertex_color_use_as_albedo = true
		hr.roughness = 0.9
		hr.cull_mode = BaseMaterial3D.CULL_DISABLED
		if ResourceLoader.exists("res://textures/roof_tiles_c.jpg"):
			hr.albedo_texture = load("res://textures/roof_tiles_c.jpg")
		if RoofTiles.on:                                     # R3: the spring hut's tiles in the tiled roofs' colour
			hr.albedo_color = RoofTiles.model_tint(hr, Color.WHITE)
		mats["hut_roof"] = hr
	springs_mi.mesh = mb.commit({"stone": stone_mat, "cobble": mats.get("cobble", stone_mat), "preview": preview_mat, "hut_roof": mats["hut_roof"], "rubble": mats.get("rubble", stone_mat)})
	springs_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_draw_reach()
	_status()


var _svc_kept := {}                       # v1.274: how it looks -> [its node, its part of the shared stonework]
## One placed thing, drawn: its node, with its part of the shared stonework put in `mb`.
func _draw_service(s: Dictionary, si: int, mb: MeshBuilder) -> Node3D:
	var C: Dictionary = Households.cfg
	var stone := Color(0.70, 0.67, 0.61)
	var S: Dictionary = C.services[s.kind]
	var yaw := svc_yaw(s)                                   # R8: NAN = square to the map, as before
	var rb := Basis.IDENTITY if is_nan(yaw) else Basis(Vector3.UP, yaw)
	var root := Node3D.new()
	root.name = s.kind
	root.position = Vector3(s.at.x, s.y, s.at.y)
	root.set_meta("svc_kind", str(s.kind))
	root.set_meta("svc_at", s.at)                          # so a click on the drawn building finds it (service_under)
	services_node.add_child(root)
	if S.has("smoke") and KilnSmoke.on():                  # smoke and fire glow, shown on days it burns (kiln_smoke.gd)
		root.add_child(KilnSmoke.make(str(S.smoke)))
	if s.has("site"):                                      # a town being founded (T2)
		_draw_town_site(root, s, mb)
		return root
	if s.has("house"):                                     # O1: an osteria house's tables on the piazza, not the building
		if ShopFronts.on and osteria_looks.has(str(s.house)):   # OS2: the front the game chose for this house
			_draw_shop_front(root, s, osteria_looks[str(s.house)], mb)
		else:
			_draw_osteria_front(root, s)
		return root
	if Towns.is_well(str(s.kind)):                         # a town's well and its piazza (W1)
		_draw_well(root, s, int(well_looks.get(si, 1)))
		return root
	if Towns.is_piazzetta(str(s.kind)) or Towns.is_second(str(s.kind)):   # B1: paving and walls as its town's piazza has them, and no well; B4: a second well has one
		var pw := Towns.well_of(int(s.get("town", 0)), services)
		_draw_well(root, s, int(well_looks.get(pw, 1)), Towns.is_second(str(s.kind)))
		return root
	if str(s.kind) == "quay":                              # Q1
		quays().draw(root, s)
		return root
	if str(s.kind) == "breakwall":                         # L4: a placeholder of plain grey boxes, sea bed to above the water
		_draw_breakwall(root, s)
		return root
	if S.has("harbour"):                                   # a dock, slipway or dockhouse (B1)
		_draw_harbour(root, s)
		return root
	if S.has("building"):                                  # a piazza-scene building (B1): built by main.gd, on a stone footing
		var hf: Array = S.half
		if int(s.get("turn", 0)) % 2 == 1 and is_nan(yaw):  # issue 14: turned a quarter
			hf = [hf[1], hf[0]]
		if not is_nan(yaw):
			root.rotation.y = yaw
		var deep := maxf(3.04, float(s.y) - float(s.get("base_low", s.y)) + 0.9)   # follow-on A: down to the low side of a slope
		mb.box("rubble" if s.has("base_low") else "stone", root.position + Vector3(0, -deep * 0.5 + 0.02, 0), Vector3(float(hf[0]) * 2.0 + 0.3, deep, float(hf[1]) * 2.0 + 0.3), rb, Color.WHITE if s.has("base_low") else stone)
		if s.has("over_water"):                            # X4: down to the sea bed
			var bfb := float(s.over_water.bed) - 0.6
			var wc2: Array = WaterBuild.cfg.get("footing_colour", [0.6, 0.56, 0.5])
			mb.box("stone", Vector3(root.position.x, (bfb + float(s.y)) * 0.5, root.position.z), Vector3(float(hf[0]) * 2.0 + 0.6, float(s.y) - bfb, float(hf[1]) * 2.0 + 0.6), rb, Color(wc2[0], wc2[1], wc2[2]))
		if building_hook.is_valid():
			building_hook.call(root, str(S.building))
		for pr0 in S.get("props", []):                       # overnight 7: a code-built building's own props (the olive press's mill)
			if pr0.has("prop"):
				var o0 := Vector3(float(pr0.at[0]), float(pr0.at[1]), float(pr0.at[2]))
				var placed0 := PropKit.add(root, str(pr0.prop), o0, float(pr0.get("yaw", 0)), str(pr0.get("variant", "")))
				if placed0 and hill:                            # set on the ground where it stands
					var wp := root.to_global(o0)
					placed0.position.y = height(wp.x, wp.z) - root.global_position.y + float(pr0.at[1])
		return root
	var pad: float = float(S.get("pad", C.services.pad))   # a model with its own stone foot (the lime kiln) asks for a smaller pad, tucked under it
	var on_paving: bool = Towns.is_stall(str(s.kind)) and not bool(C.services.get("stall_pads", false))   # G9: a stall stands straight on the piazza's cobbles
	if not bool(S.get("own_base", false)) and not on_paving:   # F4: a kit building stands on its own stone base
		var pm := str(S.get("pad_material", C.services.get("pad_material", "stone")))
		mb.box(pm, root.position + Vector3(0, -0.4, 0), Vector3(pad * 2.0, 0.86, pad * 2.0), rb, stone if pm == "stone" else Color.WHITE)   # G9: cobbled, not a white box
	if s.has("base_low") or (bool(S.get("terrace", false)) and float(s.get("y", 0.0)) - float(s.get("low", s.get("y", 0.0))) > 1.0):   # G7: the terrace under a church on a slope; follow-on A: under any building on a slope
		var tl := float(s.get("base_low", s.get("low", 0.0))) - 0.8
		var tt := float(s.y) - 0.08
		var th := int(s.get("turn", 0)) % 2 if is_nan(yaw) else 0
		mb.box("rubble" if s.has("base_low") else "stone", Vector3(root.position.x, (tl + tt) * 0.5, root.position.z), Vector3(float(S.get("half", [pad, pad])[th]) * 2.0 + float(S.get("base_margin", 1.2)), tt - tl, float(S.get("half", [pad, pad])[1 - th]) * 2.0 + float(S.get("base_margin", 1.2))), rb, Color.WHITE if s.has("base_low") else stone)
	if s.has("over_water"):                                # X4: a stone footing from the sea bed up to the floor
		var hw: Array = S.get("half", [pad, pad])
		if int(s.get("turn", 0)) % 2 == 1 and is_nan(yaw):
			hw = [hw[1], hw[0]]
		var fb := float(s.over_water.bed) - 0.6
		var ft := float(s.y) - 0.04
		var wc: Array = WaterBuild.cfg.get("footing_colour", [0.6, 0.56, 0.5])
		mb.box("stone", Vector3(root.position.x, (fb + ft) * 0.5, root.position.z), Vector3(float(hw[0]) * 2.0 + 0.8, ft - fb, float(hw[1]) * 2.0 + 0.8), rb, Color(wc[0], wc[1], wc[2]))
	if s.has("dir") and bool(S.get("own_base", false)):    # G3: turned to face where it was told to (the osteria faces its well)
		root.rotation.y = atan2((s.dir as Vector2).x, (s.dir as Vector2).y)
	if not is_nan(yaw):                                     # R8: door to the lane, plus any quarter turns by hand
		root.rotation.y = yaw
	elif int(s.get("turn", 0)) != 0 and not S.has("sit"):   # issue 14: turned by the player when placed
		root.rotation.y += int(s.turn) * PI * 0.5
	elif bool(S.get("face_downhill", false)) and hill:      # the lime kiln: its stoking mouth on the downhill side (a quarter turn at a time), unless the player turned it
		root.rotation.y += snappedf(float(Sit.place(s.at, {"half": [1.5, 1.5]}, height).yaw), PI * 0.5)
	if Towns.is_stall(str(s.kind)) and hill and bool(C.services.get("stall_legs", {}).get("on", false)):   # K5: level on sloping paving, with longer legs
		var LG: Dictionary = C.services.stall_legs
		var lg := Sit.legs(s.at, LG.feet, height)
		root.position.y = float(lg.y)
		for li in (LG.feet as Array).size():
			var gap := float(lg.gaps[li])
			if gap > float(LG.least):
				mb.box("stone", Vector3(s.at.x + float(LG.feet[li][0]), float(lg.y) - (gap + float(LG.into)) * 0.5 + 0.02, s.at.y + float(LG.feet[li][1])), Vector3(float(LG.thick), gap + float(LG.into) + 0.04, float(LG.thick)), Basis.IDENTITY, Color(LG.colour[0], LG.colour[1], LG.colour[2]))
	if S.has("sit") and hill:                              # K5: a model with a deep base of its own, set into the slope and facing downhill
		var sit := Sit.place(s.at, S.sit, height)
		root.position.y = float(sit.y)
		root.rotation.y = float(sit.yaw)
	for pr in S.props:
		if pr.has("only_outpost") and str(s.get("outpost", {}).get("kind", "")) != str(pr.only_outpost):   # K5: the day's stone or logs, by the camp's kind
			continue
		if pr.has("hut"):                                   # a plain stone store with a tiled roof (A2 stand-in): [wide, wall height, deep, roof rise]
			var hz: Array = pr.hut
			var hw := float(hz[0]) * 0.5
			var hd := float(hz[2]) * 0.5
			var wh := float(hz[1])
			var rr := float(hz[3])
			var o := root.position
			var wall := Color(0.80, 0.74, 0.64)
			var hut_tiles := RoofTiles.pale_of(Color(0.78, 0.42, 0.27))   # RC1
			var bc := building_colours(s)                        # M2: of its own stone, under slate or tiles
			if not bc.is_empty():
				wall = wall * (bc._tint as Color)
				if bc.has("_slate"):
					hut_tiles = Origins.colour("slate") * 1.3
			mb.box("stone", o + Vector3(0, wh * 0.5, 0), Vector3(hw * 2.0, wh, hd * 2.0), rb, wall)
			mb.box("stone", o + rb * Vector3(0, 0.95, hd + 0.03), Vector3(1.2, 1.9, 0.08), rb, Color(0.20, 0.14, 0.10))
			for sx in [-1.0, 1.0]:                             # gable ends
				mb.tri("stone", o + rb * Vector3(sx * hw, wh, -hd), o + rb * Vector3(sx * hw, wh, hd), o + rb * Vector3(sx * hw, wh + rr, 0), rb * Vector3(sx, 0, 0), wall)
			var ov := 0.25
			for sz2 in [-1.0, 1.0]:                            # two roof slopes, ridge along x
				var nrm := rb * Vector3(0, hd, sz2 * rr).normalized()
				var e0 := o + rb * Vector3(-hw - ov, wh - rr * ov / hd, sz2 * (hd + ov))
				var e1 := o + rb * Vector3(hw + ov, wh - rr * ov / hd, sz2 * (hd + ov))
				var r0 := o + rb * Vector3(-hw - ov, wh + rr, 0)
				var r1 := o + rb * Vector3(hw + ov, wh + rr, 0)
				mb.quad("hut_roof", e0, e1, r1, r0, nrm, hut_tiles)
			continue
		if pr.has("pillar"):
			var sz: Array = pr.pillar
			mb.box("stone", root.position + Vector3(0, float(sz[1]) * 0.5, 0), Vector3(sz[0], sz[1], sz[2]), rb, stone)
			continue
		var off := Vector3(pr.at[0], pr.at[1], pr.at[2])
		if pr.has("kit"):
			Kit.add(root, pr.kit, pr.node, Transform3D(Basis(Vector3.UP, deg_to_rad(float(pr.get("yaw", 0)))), off), _service_km())
		else:
			var variant: String = pr.get("variant", "")
			var stock := 0
			for st in trade.get("stalls", []):
				if int(st.service) == si:
					stock = int(st.stock)
			if stock < int(pr.get("from_stock", 0)):       # G1: a tray that is only on the table when there is that much to sell
				continue
			if pr.has("variant_by_stock"):                 # empty, half or full by the fish it holds (v1.59)
				variant = pr.variant_by_stock[clampi(0 if stock <= 0 else (1 if stock < 8 else 2), 0, (pr.variant_by_stock as Array).size() - 1)]
				if flag("--fullstalls"):                       # for pictures: every stall shown full
					variant = pr.variant_by_stock[(pr.variant_by_stock as Array).size() - 1]
			var pcols := building_colours(s)
			if bool(pr.get("clay", false)) and Play.on:     # M3: the pots are the colour of the town's clay
				pcols = pcols.duplicate()
				pcols["Terracotta"] = clay_colour(owner_town(s.at))
			var pname: String = str(pr.prop)
			if pr.has("variant_by_level"):                  # Z2/Z3: the boatyard's look by its level
				var vbl: Array = pr.variant_by_level
				variant = str(vbl[clampi(int(s.get("level", 2 if flag("--boatyard2") else 1)) - 1, 0, vbl.size() - 1)])
			if pr.has("prop_by_level"):                     # the lighthouse: 12 m, then 19.4 m after its free upgrade
				var pbl: Array = pr.prop_by_level
				pname = str(pbl[clampi(int(s.get("level", 1)) - 1, 0, pbl.size() - 1)])
			PropKit.add(root, pname, off, float(pr.get("yaw", 0)), variant, pcols, float(pr.get("scale", 1.0)))
	return root


## The reach view: over each house a row of markers, one per need, bright when a service is in
## reach of its door and smaller and red when not. Also counts the families for the status line.
func _draw_reach() -> void:
	Households.ready()
	var V: Dictionary = Households.cfg.view
	reach_note = ""
	if reach_view == "off" and services.is_empty():
		reach_mi.mesh = null
		return
	var town := households_town()
	var eff := households.house_efforts(town)
	var counts := Households.reach_counts(town, eff, V.needs)
	for need in V.needs:
		if Play.on and need == "food":
			reach_note += "\nfood (fish): %d of %d families fed" % [(trade.get("fed", {}) as Dictionary).size(), counts[need][1]]
		else:
			reach_note += "\n%s in reach: %d of %d families" % [need, counts[need][0], counts[need][1]]
	if reach_view == "off":
		reach_mi.mesh = null
		return
	var show: Array = V.needs if reach_view == "all" else [reach_view]
	var mb := MeshBuilder.new()
	var size: float = float(V.size)
	var dark := Color(V.unmet[0], V.unmet[1], V.unmet[2])
	for h in plots.houses:
		if h.kind == "annex":
			continue
		var id := house_id(h)
		var top: float = (float(h.get("floor_y", 0.0)) if hill else 0.0) + float(h.floors) * 3.0 + float(V.above_roof)
		for k in show.size():
			var need: String = show[k]
			var yes: bool = eff[need][id] <= float(Households.cfg.needs[need].reach)
			if Play.on and need == "food":                      # fed, not merely near a stall (v1.59)
				yes = trade.get("fed", {}).has("%s/0" % id)
			if Play.on and need == "fuel" and wood_rules():
				yes = trade.get("supplied", {}).get("fuel", {}).has("%s/0" % id)
			var c: Array = V.colours[need]
			var at := Vector3(h.m.x + (k - (show.size() - 1) * 0.5) * size * 1.25, top, h.m.y)
			var sz := size if yes else size * float(V.unmet_size)
			mb.box("flat", at, Vector3(sz, sz, sz), Basis(Vector3.UP, PI / 4) * Basis(Vector3.RIGHT, PI / 4), Color(c[0], c[1], c[2]) if yes else dark)
	reach_mi.mesh = mb.commit({"flat": flat_mat})
	reach_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _v3(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)


# ---------------------------------------------------------------- the hillside (v1.22)
#
# The plots are still worked out on the map (plots.gd knows nothing about height). Here the
# result is set on the ground: lanes follow it, each house gets a level floor at the height of
# the lane at its door, and a rubble base carries it down to the ground on the downhill side.

## Height of the ground at a spot. Flat ground is 0 everywhere.
static func height(x: float, z: float) -> float:
	var g := height_raw(x, z)
	return g if Levelling.pads.is_empty() else Levelling.apply(x, z, g)   # L1: a levelled piazza is flat


static var keep_heights := false         # on once the town is drawn (not while the land itself is being built)
static var _heights := {}
static func forget_heights() -> void:
	keep_heights = false
	_heights = {}


## The ground as the land made it, before any levelling (L1).
static func height_raw(x: float, z: float) -> float:
	if not hill:
		return 0.0
	if land == "valley" or land == "island":
		if not keep_heights:
			return valley_height(x, z)
		var at := Vector2(x, z)                              # v1.274: the land never moves: a spot asked before is remembered
		if at.x != x or at.y != z:                           # (a number finer than the list can hold: worked out as it is)
			return valley_height(x, z)
		var was = _heights.get(at)
		if was != null:
			return was
		if _heights.size() > 300000:
			_heights.clear()
		var y := valley_height(x, z)
		_heights[at] = y
		return y
	var t := maxf(0.0, 30.0 - z)                 # rises to the north (towards -z), steeper the further up
	var rise := 0.0022 * t * t if t < 90.0 else 0.0022 * 8100.0 + 0.396 * (t - 90.0)
	var ax := absf(x)                            # and to both sides, so the middle is a shallow valley
	var side := 0.0020 * ax * ax if ax < 80.0 else 0.0020 * 6400.0 + 0.32 * (ax - 80.0)
	return rise + side


## The fixed valley (v1.30): a stream valley running down to the sea (the sea is to the south,
## at height 0). A winding valley floor that climbs inland, sides that steepen into ridges,
## farm terraces cut into the upper slopes, and cliffs where the ridges meet the sea; the
## valley mouth runs down to a small beach. Every number is in plots.json -> valley.
static var V := {}
static func valley_height(x: float, z: float) -> float:
	var p := valley_parts(x, z)
	return terraced(p.x, p.y) * p.z - (1.0 - p.z) * float(V.sea_depth)


## The valley in its parts: x = the smooth height before terraces, y = how much the ground is
## terraced here (0 to 1), z = the coast (1 on land, falling to 0 out to sea, in ledges where
## the land is high). main.gd builds the ground from these so terrace walls come out crisp.
static func valley_parts(x: float, z: float) -> Vector3:
	if V.is_empty():
		V = JSON.parse_string(FileAccess.get_file_as_string("res://data/plots.json")).valley
	if land == "island":                           # the pre-made island: read from its file (scripts/island.gd)
		return Island.parts(x, z)
	var axis: float = float(V.wind) * sin(z / float(V.wind_length))
	var d := absf(x - axis)
	var inland: float = float(V.shore_z) - z
	var h: float = float(V.floor_at_shore) + float(V.floor_grade) * maxf(inland, 0.0) + float(V.floor_steepens) * pow(maxf(inland - 60.0, 0.0), 2.0)
	var s := maxf(d - float(V.floor_half_width), 0.0)
	var side: float = float(V.side_grade) * s + float(V.side_steepens) * s * s
	side = float(V.ridge) * (1.0 - exp(-side / float(V.ridge)))
	# the ridges stand higher where they reach the sea (headlands), which makes the cliffs
	side *= 1.0 + float(V.headland) * smoothstep(float(V.shore_z) - 45.0, float(V.shore_z), z) * smoothstep(20.0, 48.0, d)
	h += side
	# farm terraces on the upper slopes
	var tw := smoothstep(float(V.terraces_from), float(V.terraces_from) + 8.0, d) * smoothstep(float(V.shore_z) - 10.0, float(V.shore_z) - 22.0, z)
	tw *= 1.0 - smoothstep(112.0, 134.0, maxf(absf(x), absf(z)))     # none far away, where the ground is drawn coarsely
	# the coast: the land falls to the sea; where it is high it falls in rock ledges (a cliff)
	var zz := z + 6.0 * sin(x / 23.0) + float(V.coast_wiggle) * (sin(x / 7.3 + 1.0) + 0.5 * sin(x / 3.1 + 2.0))
	var c := clampf((float(V.shore_z) + 2.0 + float(V.cliff_width) - zz) / float(V.cliff_width), 0.0, 1.0)
	var n: float = V.cliff_ledges
	var q := c * n
	var ledged := (floorf(q) + smoothstep(0.0, float(V.ledge_riser), q - floorf(q))) / n
	c = lerpf(smoothstep(0.0, 1.0, c), ledged, smoothstep(3.0, 10.0, h))
	return Vector3(h, tw, c)


## A smooth height made into terraces: level strips terrace_step apart, each held by a wall
## that takes up the last (1 - wall_from) of the step. `tw` is how fully (0 to 1).
static func terraced(h0: float, tw: float) -> float:
	if tw <= 0.0:
		return h0
	var st: float = V.terrace_step
	var k := h0 / st
	var wf: float = V.wall_from
	return lerpf(h0, (floorf(k) + clampf((k - floorf(k) - wf) / (1.0 - wf), 0.0, 1.0)) * st, tw)


func _g3(p: Vector2, dy := 0.0) -> Vector3:
	return Vector3(p.x, height(p.x, p.y) + dy, p.y)


## The height of every lane's surface along its length. A lane is level from side to side, at
## the height of the highest ground under it (so it never sinks into the hill; on the low side
## a retaining wall is drawn). Evened out over a few metres so it does not ripple.
var _lane_ys_key := 0
func _lane_heights() -> void:
	var key := hash([plots.lines, Levelling.pads, hill, plots.half_w])      # v1.274: only again when a lane or a levelled piazza changes
	if key == _lane_ys_key and lane_ys.size() == plots.lines.size() and not _f2_checking:
		return
	_lane_ys_key = key
	lane_ys = []
	var hw := plots.half_w
	for ln in plots.lines:
		var pts: PackedVector2Array = ln.pts
		var nrm: PackedVector2Array = ln.nrm
		var raw := PackedFloat32Array()
		var is_cart := bool(ln.get("cart", false))               # carts plan D1: a cart road rides the ground along its middle, smoothed over about 5 m
		for i in pts.size():
			var a := pts[i] - nrm[i] * hw
			var b := pts[i] + nrm[i] * hw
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
		lane_ys.append(ys)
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
				var want: float = lane_ys[best][bi]
				var ys: PackedFloat32Array = lane_ys[li]
				var n := ys.size()
				var blend := mini(12, n - 1)                 # eased in over 6 m
				for k in blend + 1:
					var idx := (n - 1 - k) if at_end else k
					var f := 1.0 - float(k) / blend
					f = f * f * (3.0 - 2.0 * f)
					ys[idx] = lerpf(ys[idx], want, f)
				lane_ys[li] = ys


## The lane surface height near a spot (the ground height if no lane is near).
func lane_y_at(p: Vector2) -> float:
	if not hill:
		return 0.0
	var ns := plots.nearest_sample(p)
	if ns[0] < 0 or ns[0] >= lane_ys.size():
		return height(p.x, p.y)
	return lane_ys[ns[0]][ns[1]]


## The height of one particular lane beside a spot (v1.26), so a house at a junction takes its
## floor from the lane it stands on, not from a side lane that happens to be nearer.
func _lane_y_on(li: int, p: Vector2) -> float:
	if li < 0 or li >= lane_ys.size():
		return lane_y_at(p)
	var pts: PackedVector2Array = plots.lines[li].pts
	var best := 0
	var bd := 1e18
	for k in pts.size():
		var d := pts[k].distance_squared_to(p)
		if d < bd:
			bd = d
			best = k
	return lane_ys[li][best] if bd < 36.0 else lane_y_at(p)


## v1.278: what somebody walking stands on at a spot: the lane, a courtyard, a boat ramp and its landing, a dock or a
## pier, else the ground. G1: and a flight of steps, tread by tread as it is drawn: from a levelled piazza, on to a quay, or in a lane.
## G5: and a breakwall, with its slope down to the land.
## `walk_steps` then says whether the spot last asked about is on steps.
var walk_steps := false
func walk_y(p: Vector2) -> float:
	return maxf(stand_height(p), breakwalls().y_at(p)) if hill else 0.0


## The same without the breakwalls, whose slopes are worked out from it.
func stand_height(p: Vector2) -> float:
	walk_steps = false
	if not hill:
		return 0.0
	var y := _ground_y(p)
	for P in Levelling.pads:                                   # (a piazza's paving is drawn 5 cm over its level, as the lanes' is)
		if y == float(P.y) and not P.has("cut") and (P.at as Vector2).distance_squared_to(p) <= float(P.r) * float(P.r):
			y += 0.05
			break
	var ns := plots.nearest_sample(p)
	if ns[0] >= 0 and ns[0] < lane_ys.size() and ns[2] < plots.half_w + 0.2:
		y = maxf(y, _on_lane_y(ns[0], ns[1], p))
	y = quays().steps_y(p, y)
	if Engine.get_process_frames() != _walk_frame or services.size() != _walk_n:
		_walk_look()
	for F in _walk_flights:
		var on := p - (F[0] as Vector2)
		var d := on.dot(F[1])
		if d > -0.1 and d < float(F[2]) and absf(on.dot((F[1] as Vector2).orthogonal())) < float(F[3]):
			walk_steps = true
			y = maxf(y, float(F[4]) - (floorf(maxf(0.0, d) / float(F[5])) + 1.0) * float(F[6]))
	for s in _walk_docks:
		if (s.at as Vector2).distance_squared_to(p) > 1600.0:
			continue
		var d: Vector2 = s.get("dir", Vector2(1, 0))
		var out := (p - (s.at as Vector2)).dot(d)
		var side := absf((p - (s.at as Vector2)).dot(Vector2(-d.y, d.x)))
		var deck := float(harbour_cfg().deck_above_water)
		if str(s.kind) == "slipway":
			var SL: Dictionary = harbour_cfg().slipway
			if ramp_joins_on():                                    # W2: on its landing and the way behind it, which may bend
				y = maxf(y, _ramp_way_y(s, p))
				if out < 0.0:
					continue
			if out > -float(SL.get("landing_max", 8.0)) - 3.0 and out < 7.0 and side < float(SL.get("landing_half", 2.5)):
				var back := -out - float(SL.get("landing_max", 8.0))
				y = maxf(y, deck - 0.03 - maxf(0.0, out) * tan(deg_to_rad(16.7)) - maxf(0.0, back) * float(SL.get("step_rise", 0.2)) / float(SL.get("step_tread", 0.35)))
		elif out > -0.3 and side < 1.4:
			y = maxf(y, deck)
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
	var way := pts[i + 1] - pts[i]
	var long := maxf(way.length(), 0.01)
	var t := clampf((p - pts[i]).dot(way) / (long * long), 0.0, 1.0)
	var up := ys[i + 1] - ys[i]
	if absf(up) / long > STEP_GRADE and not bool(L.get("cart", false)):
		walk_steps = true
		var n := maxi(1, ceili(absf(up) / float(LaneStone.cfg.stairs.rise))) if StoneRun.on("stone") and StoneWall.on else 1
		t = (minf(floorf(t * n), n - 1) + 0.5) / n
	return ys[i] + up * t + 0.05


## G1: what walk_y looks through, gathered once a frame (it is asked for thousands of spots at a time): the piazzas' flights of steps
## [[the top, the way down, how long, half its width, the paving's height, a tread, a rise], ...], and the docks, piers and boat ramps.
var _walk_flights := []
var _walk_docks := []
var _walk_frame := -1                       # the frame they were gathered in, and how many things stood then
var _walk_n := -1
func _walk_look() -> void:
	_walk_frame = Engine.get_process_frames()
	_walk_n = services.size()
	_walk_flights = []
	_walk_docks = services.filter(func(s): return str(s.kind) in ["dock", "pier", "slipway"])
	var C: Dictionary = Levelling.cfg
	for s in services:
		if s.has("pad_y"):
			for st in pad_stairs(s):
				_walk_flights.append([st[2], st[3], int(st[4]) * float(C.step_tread), float(C.step_width) * 0.5, float(s.pad_y) + 0.05, float(C.step_tread), float(C.step_rise)])


## G1: the heights along somebody's way (`cum` = how far along each point is), for Movers.where: {"ys": one for each point, "treads":
## [how far along, height], with more points where there are steps, or []}. A curb is taken over a stride, not in a jump.
func walk_heights(path: PackedVector2Array, cum: PackedFloat32Array) -> Dictionary:
	Movers.ready()
	var every := float(Movers.cfg.tread_every)               # on steps: about half a tread
	var ys := PackedFloat32Array()
	var on := PackedByteArray()
	var any := false
	for q in path:
		ys.append(walk_y(q))
		on.append(1 if walk_steps else 0)
		any = any or walk_steps
	var out := {"ys": _strides(ys), "treads": []}
	if not any:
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
				hs.append(walk_y(path[i].lerp(path[i + 1], float(k) / n)))
	out.treads = [at, _strides(hs)]
	return out


static func _strides(ys: PackedFloat32Array) -> PackedFloat32Array:
	var even := ys.duplicate()
	for i in range(1, ys.size() - 1):
		even[i] = (ys[i - 1] + 2.0 * ys[i] + ys[i + 1]) * 0.25
	return even


## W2: the height of a ramp's landing and way at a spot, or -INF beside it.
func _ramp_way_y(s: Dictionary, p: Vector2) -> float:
	var r := _ramp_run(s)
	var b := RampJoin.beside(r, p)
	if b[1] > float(RampJoin.cfg().half) + 0.05:
		return -INF
	walk_steps = walk_steps or int(r.get("steps", 0)) > 0
	return RampJoin.tread_y(r, b) + 0.05


## The paving height at a spot: lane level beside a lane, the ground elsewhere.
func _pave_y(p: Vector2) -> float:
	if not hill:
		return 0.0
	var ns := plots.nearest_sample(p)
	if ns[0] >= 0 and ns[0] < lane_ys.size() and ns[2] < 4.5:
		return maxf(lane_ys[ns[0]][ns[1]], height(p.x, p.y))
	return height(p.x, p.y)


## Each house's floor height, and which end of its front the door goes (the uphill end).
func _floors() -> void:
	for h in plots.houses:
		h["floor_y"] = 0.0
		h["door_at"] = ""
		h["low_y"] = 0.0
	if not hill:
		return
	for h in plots.houses:
		var a: Vector2 = h.a
		var b: Vector2 = h.b
		var w := a.distance_to(b)
		var d_in := minf(1.45, w * 0.5)
		var dir := (b - a) / maxf(w, 0.01)
		var li: int = h.get("path", -1)
		var ya := _lane_y_on(li, a + dir * d_in - (h.back as Vector2) * 0.5)
		var yb := _lane_y_on(li, b - dir * d_in - (h.back as Vector2) * 0.5)
		h.floor_y = maxf(ya, yb)
		h["front_rise"] = absf(ya - yb)
		if absf(ya - yb) > 0.15 and h.kind != "wedge":
			# which end is "first" for the kit: the left end as seen from the lane
			var ax := Vector2(cos(h.yaw), -sin(h.yaw))
			var a_is_left: bool = (a - (h.m as Vector2)).dot(ax) < 0.0
			var a_up := ya > yb
			h.door_at = "first" if a_up == a_is_left else "last"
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


## The uphill side of each house (v1.23). Where the hill stands above the floor against a wall
## that is open (not a lane front, not shared), a level back yard is cut into the hill and held
## by a retaining wall. Where there is no room, or the cut would be too high, the hill runs up
## to the wall and the floors below the ground get no windows there. Numbers: plots.json -> hill.
func _uphill() -> void:
	yards = []
	var mr := maps_rect()
	var cells_x := int(mr.size.x / CUT_CELL)
	var cells_z := int(mr.size.y / CUT_CELL)
	cut = PackedByteArray()
	cut.resize(cells_x * cells_z)
	dug = PackedByteArray()
	dug.resize(cells_x * cells_z)
	if _replanned or _court_cut.size() != cut.size():       # courtyards follow the plan, not what is built so far
		_courtyards()
		_court_cut = cut.duplicate()
	else:
		cut = _court_cut.duplicate()
	for h in plots.houses:
		h["buried"] = {}
		h["doors"] = {}
	if hill:
		var H: Dictionary = plots.cfg.hill
		for hi in plots.houses.size():
			var h: Dictionary = plots.houses[hi]
			if h.has("cottage"):                                  # v1.217: its whole yard is its own (base, earth and walls)
				_cut_out(h.poly)
				continue
			var near := []
			for j in plots.houses.size():
				if j != hi and (plots.houses[j].c as Vector2).distance_to(h.c) < 30.0:
					near.append(plots.houses[j])
			var ax := Vector2(cos(h.yaw), -sin(h.yaw))
			var n: Vector2 = -(h.back as Vector2)
			var local: Array = h.local
			var cnt := local.size()
			var fy: float = h.floor_y
			for i in cnt:
				if not (h.faces[i] in ["side", "back"]):
					continue
				var p: Vector2 = (h.m as Vector2) + ax * local[i].x + n * local[i].y
				var q: Vector2 = (h.m as Vector2) + ax * local[(i + 1) % cnt].x + n * local[(i + 1) % cnt].y
				var length := p.distance_to(q)
				if length < 1.0:
					continue
				var dir := (q - p) / length
				var out := Vector2(-dir.y, dir.x)
				if out.dot((p + q) * 0.5 - (h.c as Vector2)) < 0.0:
					out = -out
				# how far the hill stands above the floor along this wall, and over which part of it
				var steps := maxi(2, int(ceil(length)))
				var s0 := -1.0
				var s1 := -1.0
				var dig_max := -1e9
				for k in steps + 1:
					var sd := length * k / steps
					var at := p + dir * sd + out * 0.4
					var dig := _ground_y(at) - fy
					dig_max = maxf(dig_max, dig)
					if dig > float(H.dig_min) * 0.5:
						if s0 < 0.0:
							s0 = sd
						s1 = sd
				if dig_max < float(H.dig_min):
					continue
				# room for a yard: how far out from the wall the ground is free of lanes and houses
				var free := 0.0
				var d := 0.6
				var blocked := s1 - s0 < 1.5
				while not blocked and d <= float(H.yard_depth) + 0.45:
					var m := maxi(2, int(ceil(s1 - s0)))
					for k in m + 1:
						var pt := p + dir * lerpf(s0 + 0.3, s1 - 0.3, float(k) / m) + out * d
						if plots.lane_at(pt) != 0:
							blocked = true
						for o in near:
							if Plots._inside(o.poly, pt):
								blocked = true
								break
						if blocked:
							break
					if not blocked:
						free = d
					d += 0.4
				var depth := minf(float(H.yard_depth), free - 0.3)
				var cut_h := -1e9
				if depth >= float(H.yard_min):
					for k in steps + 1:
						var at2 := p + dir * lerpf(s0, s1, float(k) / steps) + out * depth
						cut_h = maxf(cut_h, _ground_y(at2) - fy)
				if depth >= float(H.yard_min) and cut_h <= float(H.cut_max):
					yards.append({"poly": [p + dir * s0, p + dir * s1, p + dir * s1 + out * depth, p + dir * s0 + out * depth], "y": fy, "out": out})
					_cut_out([p + dir * s0 - out * 0.3, p + dir * s1 - out * 0.3, p + dir * s1 + out * depth, p + dir * s0 + out * depth])
	_burial()
	_cut_pads()
	if mats.has("field"):
		var img := Image.create_from_data(cells_x, cells_z, false, Image.FORMAT_R8, cut)
		(mats["field"] as ShaderMaterial).set_shader_parameter("cut_tex", ImageTexture.create_from_image(img))
		(mats["field"] as ShaderMaterial).set_shader_parameter("cut_rect", Vector4(mr.position.x, mr.position.y, 1.0 / mr.size.x, 1.0 / mr.size.y))
		maps_to_shader(mats["field"])


## Courtyards on a hillside (v1.25). The open ground inside a closed block is made level: one
## level if the hill rises little across it, otherwise terraces a fixed height apart, each with
## a rubble wall below it. Numbers: plots.json -> hill.court.
func block_paved() -> bool:
	return block_paving or bool(plots.cfg.fill.get("block_paving", false))


func _courtyards() -> void:
	court = PackedFloat32Array()
	court_draw = PackedFloat32Array()
	courts = 0
	var nx: int = plots._nx
	var nz: int = plots._nz
	if not block_paved():                                    # R6: the ground inside a block is left as the island's own
		return
	if not hill or nx == 0 or plots._mark.size() != nx * nz:
		return
	var C: Dictionary = plots.cfg.hill.court
	var cell: float = plots._cell
	var ox: float = plots._ox
	var oz: float = plots._oz
	var built := PackedByteArray()
	built.resize(nx * nz)
	for h in _planned:
		var hs: Vector2 = plots.rs(h.poly[0]) - h.poly[0]        # to the plots' raster (J2: islands lie side by side in it)
		var lo := Vector2(1e9, 1e9)
		var hi := Vector2(-1e9, -1e9)
		for q in h.poly:
			lo = lo.min(q + hs)
			hi = hi.max(q + hs)
		for iz in range(maxi(0, int((lo.y - oz) / cell)), mini(nz, int((hi.y - oz) / cell) + 1)):
			for ix in range(maxi(0, int((lo.x - ox) / cell)), mini(nx, int((hi.x - ox) / cell) + 1)):
				if Plots._inside(h.poly, Vector2(ox + (ix + 0.5) * cell, oz + (iz + 0.5) * cell) - hs):
					built[iz * nx + ix] = 1
	court.resize(nx * nz)
	court.fill(NAN)
	var seen := PackedByteArray()
	seen.resize(nx * nz)
	var stack := PackedInt32Array()
	for k0 in nx * nz:
		if seen[k0] != 0 or plots._mark[k0] != 2 or built[k0] != 0:
			continue
		var cells := PackedInt32Array()
		var hs := []
		stack.append(k0)
		while stack.size() > 0:
			var k := stack[stack.size() - 1]
			stack.resize(stack.size() - 1)
			if seen[k] != 0 or plots._mark[k] != 2 or built[k] != 0:
				continue
			seen[k] = 1
			cells.append(k)
			var ix := k % nx
			var hp := plots.ws(Vector2(ox + (ix + 0.5) * cell, oz + (k / nx + 0.5) * cell))
			hs.append(height(hp.x, hp.y))
			if ix > 0:
				stack.append(k - 1)
			if ix < nx - 1:
				stack.append(k + 1)
			if k >= nx:
				stack.append(k - nx)
			if k < nx * nz - nx:
				stack.append(k + nx)
		if cells.size() * cell * cell < float(C.min_area):
			continue
		courts += 1
		var sorted := hs.duplicate()
		sorted.sort()
		var h_min: float = sorted[0]
		var h_max: float = sorted[sorted.size() - 1]
		if h_max - h_min <= float(C.one_level_max):
			for n in cells.size():
				court[cells[n]] = sorted[sorted.size() / 2]
			continue
		# terraces: straight strips across the slope, along whichever of the map's two directions
		# the hill climbs more steeply, each at the middle height of the ground it covers
		var c_lo := Vector2i(1 << 30, 1 << 30)
		var c_hi := Vector2i(-1, -1)
		for k in cells:
			c_lo = c_lo.min(Vector2i(k % nx, k / nx))
			c_hi = c_hi.max(Vector2i(k % nx, k / nx))
		var mid := plots.ws(Vector2(ox + (c_lo.x + c_hi.x + 1) * 0.5 * cell, oz + (c_lo.y + c_hi.y + 1) * 0.5 * cell))
		var gx := absf(height(mid.x + 2.0, mid.y) - height(mid.x - 2.0, mid.y)) / 4.0
		var gz := absf(height(mid.x, mid.y + 2.0) - height(mid.x, mid.y - 2.0)) / 4.0
		var along_z := gz >= gx
		var width := clampf(float(C.terrace) / maxf(maxf(gx, gz), 0.01), float(C.strip_min), float(C.strip_max))
		var per := maxi(1, int(round(width / cell)))
		var strips := {}
		for n in cells.size():
			var k: int = cells[n]
			var si := ((k / nx - c_lo.y) if along_z else (k % nx - c_lo.x)) / per
			if not strips.has(si):
				strips[si] = []
			strips[si].append(hs[n])
		for si in strips:
			(strips[si] as Array).sort()
		for n in cells.size():
			var k: int = cells[n]
			var si := ((k / nx - c_lo.y) if along_z else (k % nx - c_lo.x)) / per
			var arr: Array = strips[si]
			court[k] = arr[arr.size() / 2]
	# spread one square under houses, and under lanes that are no lower, so no gap shows
	court_draw = court.duplicate()
	var mr := maps_rect()
	var cut_x := int(mr.size.x / CUT_CELL)
	var cut_z := int(mr.size.y / CUT_CELL)
	for iz in nz:
		for ix in nx:
			var k := iz * nx + ix
			var centre := plots.ws(Vector2(ox + (ix + 0.5) * cell, oz + (iz + 0.5) * cell))
			var by_lane := false
			if is_nan(court[k]):
				var best := NAN
				for d in [[-1, 0], [1, 0], [0, -1], [0, 1], [-1, -1], [1, -1], [-1, 1], [1, 1]]:
					var jx: int = ix + d[0]
					var jz: int = iz + d[1]
					if jx >= 0 and jz >= 0 and jx < nx and jz < nz and not is_nan(court[jz * nx + jx]):
						best = court[jz * nx + jx] if is_nan(best) else maxf(best, court[jz * nx + jx])
				if not is_nan(best) and (built[k] != 0 or (plots._lane[k] != 0 and lane_y_at(centre) >= best - 0.03)):
					court_draw[k] = best
				continue
			for d in [[-1, 0], [1, 0], [0, -1], [0, 1]]:
				var jx: int = ix + d[0]
				var jz: int = iz + d[1]
				if jx >= 0 and jz >= 0 and jx < nx and jz < nz and plots._lane[jz * nx + jx] != 0:
					by_lane = true
			if by_lane:
				continue
			# the hill is not drawn where a courtyard is
			var mc := map_spot(centre)
			if is_inf(mc.x):
				continue
			for cz in range(maxi(0, int((mc.y - cell * 0.5 - mr.position.y) / CUT_CELL)), mini(cut_z, int((mc.y + cell * 0.5 - mr.position.y) / CUT_CELL) + 1)):
				for cx in range(maxi(0, int((mc.x - cell * 0.5 - mr.position.x) / CUT_CELL)), mini(cut_x, int((mc.x + cell * 0.5 - mr.position.x) / CUT_CELL) + 1)):
					cut[cz * cut_x + cx] = 255


## The level of the courtyard paving at a spot, or NAN where there is no courtyard.
func court_at(p: Vector2) -> float:
	if court.size() == 0:
		return NAN
	p = plots.rs(p)
	var ix := int(floor((p.x - plots._ox) / plots._cell))
	var iz := int(floor((p.y - plots._oz) / plots._cell))
	if ix < 0 or iz < 0 or ix >= plots._nx or iz >= plots._nz:
		return NAN
	return court[iz * plots._nx + ix]


## The ground as built: the courtyard paving where there is a courtyard, the hill elsewhere.
func _ground_y(p: Vector2) -> float:
	var c := court_at(p)
	return height(p.x, p.y) if is_nan(c) else c


## Draw the levelled courtyards: paving, and a rubble wall wherever one level stands above the
## next, above a lane, or below a lane.
func _draw_courts(mb: MeshBuilder) -> void:
	if court_draw.size() == 0:
		return
	var nx: int = plots._nx
	var nz: int = plots._nz
	var cell: float = plots._cell
	var ox: float = plots._ox
	var oz: float = plots._oz
	for iz in nz:
		var start := -1
		var level := 0.0
		for ix in nx + 1:
			var v := NAN
			if ix < nx:
				v = court_draw[iz * nx + ix]
				if not is_nan(v) and cut_at(plots.ws(Vector2(ox + (ix + 0.5) * cell, oz + (iz + 0.5) * cell))):
					v = NAN
			if start >= 0 and (is_nan(v) or absf(v - level) > 0.001):
				var r0 := plots.ws(Vector2(ox + start * cell, oz + iz * cell))    # a row lies on one island
				var x0 := r0.x
				var x1 := r0.x + (ix - start) * cell
				var z0 := r0.y
				mb.quad("cobble", Vector3(x0, level + 0.03, z0), Vector3(x1, level + 0.03, z0), Vector3(x1, level + 0.03, z0 + cell), Vector3(x0, level + 0.03, z0 + cell), Vector3.UP)
				start = -1
			if start < 0 and not is_nan(v):
				start = ix
				level = v
	for iz in nz:
		for ix in nx:
			var lv := court[iz * nx + ix]
			if is_nan(lv):
				continue
			var c := plots.ws(Vector2(ox + (ix + 0.5) * cell, oz + (iz + 0.5) * cell))
			if cut_at(c):
				continue
			for d in [[-1, 0], [1, 0], [0, -1], [0, 1]]:
				var jx: int = ix + d[0]
				var jz: int = iz + d[1]
				if jx < 0 or jz < 0 or jx >= nx or jz >= nz:
					continue
				var dv := Vector2(d[0], d[1])
				var e := c + dv * (cell * 0.5)
				var t := Vector2(-dv.y, dv.x) * (cell * 0.5)
				var other := court[jz * nx + jx]
				var lo := NAN
				var hi := lv + 0.03
				var face := dv                                   # the way the wall faces
				if not is_nan(other):
					if other < lv - 0.02:
						lo = other
				elif plots._lane[jz * nx + jx] != 0:
					var ly := lane_y_at(c + dv * cell)
					if lv > ly + 0.05:
						lo = ly - 0.3
					elif lv < ly - 0.05:
						lo = lv
						hi = ly + 0.05
						face = -dv
				if not is_nan(lo):
					mb.quad("rubble", _v3(e - t, lo), _v3(e + t, lo), _v3(e + t, hi), _v3(e - t, hi), Vector3(face.x, 0, face.y))


## Which parts of which walls are below the ground or the lane outside them (v1.26), and where
## the doors on second lanes go. Measured a metre at a time along every wall that is not shared:
## a floor whose foot is more than bury_from below what is outside gets no openings there.
## A wall on a second lane keeps its door only if the lane is within door_reach of the floor
## near one end of it; the door then goes at that end.
func _burial() -> void:
	if not hill:
		return
	var H: Dictionary = plots.cfg.hill
	var gh: float = Kit.dim("ground_h")
	var uh: float = Kit.dim("upper_h")
	for h in plots.houses:
		if h.has("cottage"):
			continue
		var fy: float = h.floor_y
		for i in (h.local as Array).size():
			var w := _wall(h, i)
			if w.face == "party" or w.len < 1.0:
				continue
			var steps := maxi(1, int(round(float(w.len))))
			var segs := []
			for k in steps:
				var u0 := float(w.len) * k / steps
				var u1 := float(w.len) * (k + 1) / steps
				var at: Vector2 = (w.p as Vector2) + (w.dir as Vector2) * ((u0 + u1) * 0.5) + (w.out as Vector2) * 0.45
				var dig := _foot_y(at, w.face, fy) - fy
				var under := 0
				for f in int(h.floors) - 1:
					if dig > (0.0 if f == 0 else gh + uh * (f - 1)) + float(H.bury_from):
						under = f + 1
				if under > 0:
					if not segs.is_empty() and int(segs[-1][2]) == under and absf(float(segs[-1][1]) - u0) < 0.01:
						segs[-1][1] = u1
					else:
						segs.append([u0, u1, under])
			if not segs.is_empty():
				h.buried[i] = segs
			if i != 0 and w.face == "lane" and h.kind != "wedge":
				var best := ""
				var best_d: float = H.door_reach
				for end in ["first", "last"]:
					var u := minf(1.3, float(w.len) * 0.5)
					var at2: Vector2 = (w.p as Vector2) + (w.dir as Vector2) * (u if end == "first" else float(w.len) - u) + (w.out as Vector2) * 0.9
					var d := absf(_pave_y(at2) - fy)
					if d < best_d:
						best_d = d
						best = end
				# v1.43: no door at floor level, but the lane meets an upper floor: the door goes there
				# anywhere along the wall, a metre at a time, clear of the corners
				var up := 0
				var up_u := 0.0
				var UD: Dictionary = H.get("upper_door", {})
				if best == "" and kit_bases and bool(UD.get("on", false)) and Kit.has("door_2400_upper") and w.len >= 2.4:
					best_d = 99.0
					for f in range(1, int(h.floors)):
						var lvl := fy + gh + uh * (f - 1)
						var u := 1.0
						while u <= float(w.len) - 1.0:
							var at2: Vector2 = (w.p as Vector2) + (w.dir as Vector2) * u + (w.out as Vector2) * 0.9
							var over := _pave_y(at2) - lvl               # the lane above (+) or below (-) that floor
							if over <= float(UD.above) and over >= -float(UD.below) and absf(over) < best_d:
								best_d = absf(over)
								up = f
								up_u = u
							u += 0.5
				h.doors[i] = best if best != "" else ("none" if up == 0 else "u%.2f@%d" % [up_u, up])
				if up > 0:
					var um: Vector2 = (w.p as Vector2) + (w.dir as Vector2) * up_u
					_dbg.append("updoor %.0f,%.1f,%.0f,%.0f floor %d" % [um.x, fy + gh + uh * (up - 1) + 1.0, um.y, rad_to_deg(atan2(w.out.x, w.out.y)), up])


## Mark a four-sided piece of ground as dug out, so the hill is not drawn there.
func _cut_out(poly: Array) -> void:
	var mr := maps_rect()
	var cells_x := int(mr.size.x / CUT_CELL)
	var cells_z := int(mr.size.y / CUT_CELL)
	var m0 := map_spot(poly[0])
	if is_inf(m0.x):
		return
	var sh: Vector2 = m0 - poly[0]                         # the whole piece is on one island
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	for q in poly:
		lo = lo.min(q + sh)
		hi = hi.max(q + sh)
	for iz in range(maxi(0, int((lo.y - mr.position.y) / CUT_CELL)), mini(cells_z, int((hi.y - mr.position.y) / CUT_CELL) + 1)):
		for ix in range(maxi(0, int((lo.x - mr.position.x) / CUT_CELL)), mini(cells_x, int((hi.x - mr.position.x) / CUT_CELL) + 1)):
			if Plots._inside(poly, Vector2((ix + 0.5) * CUT_CELL + mr.position.x, (iz + 0.5) * CUT_CELL + mr.position.y) - sh):
				cut[iz * cells_x + ix] = 255
				dug[iz * cells_x + ix] = 255


## Has a back yard been dug out at this spot?
func cut_at(p: Vector2) -> bool:
	var mr := maps_rect()
	var m := map_spot(p)
	if is_inf(m.x) or m.x < mr.position.x or m.y < mr.position.y:
		return false
	var cells_x := int(mr.size.x / CUT_CELL)
	var ix := int((m.x - mr.position.x) / CUT_CELL)
	var iz := int((m.y - mr.position.y) / CUT_CELL)
	return ix < cells_x and iz < int(mr.size.y / CUT_CELL) and dug.size() > 0 and dug[iz * cells_x + ix] != 0


## The back yards: paving at the house's floor level, and a rubble wall with a stone cap along
## the back and both ends, standing a little above the hill it holds.
## S2: the walls round the yards cut into the hill, in the same separate stones and flat caps as the lanes' walls.
func _stone_yards(H: Dictionary) -> void:
	var isles := {}
	for yd in yards:
		var nm := isle_name(yd.poly[0])
		if not isles.has(nm):
			isles[nm] = []
		isles[nm].append(yd)
	lane_stone.only_yards(isles)
	for nm in isles:
		var works := []                                        # [line, bottoms, tops, face, with caps]
		for yd in isles[nm]:
			var q: Array = yd.poly
			var y: float = yd.y
			var mid: Vector2 = ((q[0] as Vector2) + q[1] + q[2] + q[3]) * 0.25
			var line := PackedVector2Array([q[0]])
			for e in [[0, 3], [3, 2], [2, 1]]:
				var a: Vector2 = q[e[0]]
				var b: Vector2 = q[e[1]]
				var segs := maxi(1, int(ceil(a.distance_to(b))))
				for k in range(1, segs + 1):
					line.append(a.lerp(b, float(k) / segs))
			var t := (line[1] - line[0]).normalized()
			var face := 1.0 if Vector2(t.y, -t.x).dot(mid - line[0]) > 0.0 else -1.0
			var top := PackedFloat32Array()
			var bot := PackedFloat32Array()
			for p in line:
				top.append(maxf(_ground_y(p) + float(H.wall_over), y + float(H.wall_min)))
				bot.append(y - 0.2)
			works.append([line, bot, top, face, true])
			var out := PackedVector2Array()                      # the outer face, where the ground behind lies well below the wall's top
			var ot := PackedFloat32Array()
			var ob := PackedFloat32Array()
			for i in line.size() + 1:
				var low := INF
				var o := Vector2.ZERO
				if i < line.size():
					var tn := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
					o = line[i] - Vector2(tn.y, -tn.x) * face * float(H.wall_thick)
					low = _ground_y(o)
				if i < line.size() and top[i] - low > 0.3:
					out.append(o)
					ot.append(top[i])
					ob.append(low - 0.3)
				else:
					if out.size() > 1:
						works.append([out, ob, ot, -face, false])
					out = PackedVector2Array()
					ot = PackedFloat32Array()
					ob = PackedFloat32Array()
		lane_stone.yards(nm, works, StoneWall.tint(Origins.colour(Origins.of_island(nm))), _rows_from(works[0][0][0]), float(H.wall_thick) + 0.12)


func _draw_backyards(mb: MeshBuilder) -> void:
	if not hill or yards.is_empty():
		lane_stone.only_yards({})                              # A3 (v1.342): the last yard is gone, so its garden walls go too
		return
	var H: Dictionary = plots.cfg.hill
	var thick: float = H.wall_thick
	var cap := Color(0.74, 0.71, 0.65)
	var stone: bool = StoneRun.on("stone") and StoneWall.on
	if stone:
		_stone_yards(H)
	for yd in yards:
		var q: Array = yd.poly
		var y: float = yd.y
		# R6: the floor of the cut is trodden earth, not cobbles (the hill is not drawn here, so something must be)
		mb.quad("cobble" if block_paved() else "yard_earth", _v3(q[0], y + 0.02), _v3(q[1], y + 0.02), _v3(q[2], y + 0.02), _v3(q[3], y + 0.02), Vector3.UP)
		if stone:
			continue
		var mid: Vector2 = ((q[0] as Vector2) + q[1] + q[2] + q[3]) * 0.25
		for e in [[3, 2, 0.0], [0, 3, 0.03], [1, 2, 0.03]]:
			var a: Vector2 = q[e[0]]
			var b: Vector2 = q[e[1]]
			var nn := Vector2(-(b - a).y, (b - a).x).normalized()        # pointing away from the yard
			if nn.dot((a + b) * 0.5 - mid) < 0.0:
				nn = -nn
			a -= nn * float(e[2])
			b -= nn * float(e[2])
			var segs := maxi(1, int(ceil(a.distance_to(b))))
			for k in segs:
				var p0 := a.lerp(b, float(k) / segs)
				var p1 := a.lerp(b, float(k + 1) / segs)
				var t0 := maxf(_ground_y(p0) + float(H.wall_over), y + float(H.wall_min))
				var t1 := maxf(_ground_y(p1) + float(H.wall_over), y + float(H.wall_min))
				var o0 := p0 + nn * thick
				var o1 := p1 + nn * thick
				var bot := minf(y, minf(_ground_y(o0), _ground_y(o1))) - 0.3
				mb.quad("rubble", _v3(p0, y - 0.2), _v3(p1, y - 0.2), _v3(p1, t1), _v3(p0, t0), Vector3(-nn.x, 0, -nn.y))
				mb.quad("rubble", _v3(o0, bot), _v3(o1, bot), _v3(o1, t1), _v3(o0, t0), Vector3(nn.x, 0, nn.y))
				mb.quad("stone", _v3(p0, t0), _v3(p1, t1), _v3(o1, t1), _v3(o0, t0), Vector3.UP, cap)
			# close the two ends of this stretch of wall
			for end in [[a, 1.0], [b, -1.0]]:
				var pe: Vector2 = end[0]
				var te := maxf(_ground_y(pe) + float(H.wall_over), y + float(H.wall_min))
				var oe := pe + nn * thick
				var along := (a - b).normalized() * float(end[1])
				mb.quad("rubble", _v3(pe, y - 0.2), _v3(oe, y - 0.2), _v3(oe, te), _v3(pe, te), Vector3(along.x, 0, along.y))


## A house wall in the world: its two ends, its direction, the way it faces and what it looks onto.
func _wall(h: Dictionary, i: int) -> Dictionary:
	var ax := Vector2(cos(h.yaw), -sin(h.yaw))
	var n: Vector2 = -(h.back as Vector2)
	var local: Array = h.local
	var cnt := local.size()
	var p: Vector2 = (h.m as Vector2) + ax * local[i].x + n * local[i].y
	var q: Vector2 = (h.m as Vector2) + ax * local[(i + 1) % cnt].x + n * local[(i + 1) % cnt].y
	var length := p.distance_to(q)
	var dir := (q - p) / maxf(length, 0.001)
	var out := Vector2(-dir.y, dir.x)
	if out.dot((p + q) * 0.5 - (h.c as Vector2)) < 0.0:
		out = -out
	return {"p": p, "q": q, "len": length, "dir": dir, "out": out, "face": h.faces[i]}


## The ground a wall stands on at a spot just outside it: the lane or paving beside a lane,
## a back yard's floor where one has been cut, the hill elsewhere.
func _foot_y(at: Vector2, face: String, fy: float) -> float:
	if cut_at(at):
		return fy
	return _pave_y(at) if face == "lane" else _ground_y(at)


## The base under each house (v1.24): rubble stone from the floor down into the ground, leaning
## outward a little towards its foot (a batter), with a stone band along its top where it shows.
## A tall base on a lane gets a cellar door; a middling one gets small barred vents.
## Numbers: plots.json -> hill.base.
var _bases_sig := 0
func _draw_bases() -> void:
	_bases_sig = _bases_key()
	var mb := MeshBuilder.new()
	for c in base_kit.get_children():
		c.queue_free()
	if kit_bases and hill and show_houses:
		_kit_bases()
		bases_mi.mesh = mb.commit(mats)
		return
	if not mats.has("hole"):
		var hm := StandardMaterial3D.new()
		hm.albedo_color = Color(0.05, 0.045, 0.04)
		hm.roughness = 1.0
		mats["hole"] = hm
	if hill and show_houses:
		var B: Dictionary = plots.cfg.hill.base
		var band := Color(0.78, 0.75, 0.69)
		for h in plots.houses:
			if h.has("cottage"):
				continue
			var fy: float = h.floor_y
			var cnt: int = (h.local as Array).size()
			var rng := RandomNumberGenerator.new()
			rng.seed = int(h.seed) * 131 + 17
			for i in cnt:
				var w := _wall(h, i)
				if w.len < 0.3:
					continue
				var out3 := Vector3(w.out.x, 0, w.out.y)
				var lane: bool = w.face == "lane"
				var lean: float = float(B.batter_lane) if lane else float(B.batter)
				var segs := maxi(1, int(ceil(float(w.len) / 1.0)))
				var hs := []                                      # how much base shows at each sample
				var feet := []
				for k in segs + 1:
					var at: Vector2 = (w.p as Vector2).lerp(w.q, float(k) / segs)
					var g := _foot_y(at + (w.out as Vector2) * 0.45, w.face, fy)
					hs.append(fy - g)
					feet.append(g)
				for k in segs:
					var p0: Vector2 = (w.p as Vector2).lerp(w.q, float(k) / segs)
					var p1: Vector2 = (w.p as Vector2).lerp(w.q, float(k + 1) / segs)
					var h0: float = maxf(0.0, hs[k])
					var h1: float = maxf(0.0, hs[k + 1])
					if w.face == "party":
						h0 = 0.0
						h1 = 0.0
					if maxf(hs[k], hs[k + 1]) < -0.05 and w.face != "party":
						continue                                  # the ground is above the floor here: nothing shows
					var b0: float = minf(float(feet[k]), fy) - 0.4
					var b1: float = minf(float(feet[k + 1]), fy) - 0.4
					var o0: float = 0.07 + minf(float(B.batter_max), lean * (fy - b0))
					var o1: float = 0.07 + minf(float(B.batter_max), lean * (fy - b1))
					var top := fy - 0.004
					mb.quad("rubble", _v3(p0 + (w.out as Vector2) * o0, b0), _v3(p1 + (w.out as Vector2) * o1, b1),
						_v3(p1 + (w.out as Vector2) * 0.07, top), _v3(p0 + (w.out as Vector2) * 0.07, top), out3)
					# the stone band along the top, where at least a little base shows
					if maxf(h0, h1) > float(B.band_from):
						var bw: float = B.band_out
						var bh: float = B.band_h
						var a0 := p0 + (w.out as Vector2) * (0.07 + bw)
						var a1 := p1 + (w.out as Vector2) * (0.07 + bw)
						mb.quad("stone", _v3(a0, top - bh), _v3(a1, top - bh), _v3(a1, top + 0.01), _v3(a0, top + 0.01), out3, band)
						mb.quad("stone", _v3(p0, top + 0.01), _v3(p1, top + 0.01), _v3(a1, top + 0.01), _v3(a0, top + 0.01), Vector3.UP, band)
						mb.quad("stone", _v3(p0, top - bh), _v3(p1, top - bh), _v3(a1, top - bh), _v3(a0, top - bh), Vector3.DOWN, band.darkened(0.3))
				if w.len < 3.0:
					continue
				if not lane:                                   # v1.168: a tall base facing away from the lanes: barred vents high up
					if str(w.get("face", "")) == "party" or not B.has("back_vent_from"):
						continue
					var dir3b := Vector3(w.dir.x, 0, w.dir.y)
					var basis_b := Basis(dir3b, Vector3.UP, out3)
					var last_u := -INF
					for kb in segs:
						var hb: float = minf(hs[kb], hs[kb + 1])
						var ub := (float(kb) + 0.5) / segs * float(w.len)
						if hb < float(B.back_vent_from) or ub < 0.9 or ub > float(w.len) - 0.9 or ub - last_u < float(B.back_vent_every):
							continue
						var ctrb: Vector2 = (w.p as Vector2) + (w.dir as Vector2) * ub
						var vyb: float = fy - float(B.back_vent_below)
						var offb: float = 0.07 + minf(float(B.batter_max), lean * (fy - vyb + 0.4)) + 0.02
						var c3b := _v3(ctrb + (w.out as Vector2) * offb, vyb)
						mb.box("stone", c3b, Vector3(0.74, 0.54, 0.10), basis_b, band)
						mb.box("hole", c3b + out3 * 0.03, Vector3(0.52, 0.32, 0.08), basis_b)
						for bar in 3:
							mb.box("stone", c3b + out3 * 0.06 + dir3b * (-0.13 + 0.13 * bar), Vector3(0.025, 0.32, 0.03), basis_b, Color(0.16, 0.15, 0.14))
						last_u = ub
					continue
				# openings in a base that faces a lane: one cellar door where it is tall enough,
				# otherwise small vents
				var dir3 := Vector3(w.dir.x, 0, w.dir.y)
				var basis := Basis(dir3, Vector3.UP, out3)
				var door_done := false
				var k := 0
				while k < segs:
					var hh: float = minf(hs[k], hs[k + 1])
					var u := (float(k) + 0.5) / segs * float(w.len)
					var ctr: Vector2 = (w.p as Vector2) + (w.dir as Vector2) * u
					var gy: float = maxf(feet[k], feet[k + 1])
					var off: float = 0.07 + minf(float(B.batter_max), lean * (fy - gy + 0.4)) + 0.02
					if not door_done and hh >= float(B.door_from) and u > 1.0 and u < float(w.len) - 1.0:
						var dw: float = B.door_w
						var dh: float = minf(float(B.door_h), hh - 0.22)
						var c3 := _v3(ctr + (w.out as Vector2) * off, gy)
						mb.box("stone", c3 + Vector3(0, dh * 0.5 + 0.06, 0), Vector3(dw + 0.34, dh + 0.12, 0.10), basis, band)
						mb.box("wood", c3 + Vector3(0, dh * 0.5, 0) + out3 * 0.03, Vector3(dw, dh, 0.08), basis, Color(0.36, 0.27, 0.19))
						for pl in 4:                                # the gaps between planks
							mb.box("hole", c3 + Vector3(0, dh * 0.5, 0) + out3 * 0.05 + dir3 * (dw * (pl + 1) / 5.0 - dw * 0.5), Vector3(0.012, dh - 0.04, 0.05), basis)
						mb.box("hole", c3 + Vector3(0, dh * 0.55, 0) + out3 * 0.08 + dir3 * (dw * 0.32), Vector3(0.05, 0.12, 0.03), basis)
						door_done = true
						_dbg.append("cellar %.0f,%.1f,%.0f,%.0f" % [ctr.x, gy + 1.0, ctr.y, rad_to_deg(atan2(w.out.x, w.out.y))])
						k += 3
						continue
					if hh >= float(B.vent_from) and hh < float(B.door_from) and u > 0.8 and u < float(w.len) - 0.8 and rng.randf() < float(B.vent_chance):
						var c3v := _v3(ctr + (w.out as Vector2) * off, gy + hh * 0.5 + 0.05)
						mb.box("stone", c3v, Vector3(0.74, 0.54, 0.10), basis, band)
						mb.box("hole", c3v + out3 * 0.03, Vector3(0.52, 0.32, 0.08), basis)
						for bar in 3:
							mb.box("stone", c3v + out3 * 0.06 + dir3 * (-0.13 + 0.13 * bar), Vector3(0.025, 0.32, 0.03), basis, Color(0.16, 0.15, 0.14))
						k += 3
						continue
					k += 1
	bases_mi.mesh = mb.commit(mats)


## H2: which houses stand on a base of their own wall's stone. When that changes (a house is plastered at Level 2, say) the
## bases are drawn again.
func _bases_key() -> int:
	var out := [StoneRun.on("level1")]
	if out[0] and hill:
		for h in plots.houses:
			if not h.has("cottage") and house_bare(h):
				out.append([h.m, look_stone(h), int(h.get("seed", 0))])
	return hash(out)


## H2: how much of the base under a house shows, at the most, on its open walls.
func _base_most(h: Dictionary) -> float:
	var most := 0.0
	for i in (h.local as Array).size():
		var w := _wall(h, i)
		if w.len < 0.3 or w.face == "party":
			continue
		for k in 3:
			var at: Vector2 = (w.p as Vector2).lerp(w.q, k * 0.5)
			most = maxf(most, float(h.floor_y) - _foot_y(at + (w.out as Vector2) * 0.45, w.face, float(h.floor_y)))
	return most


## The base under each house as kit pieces (v1.42, tools/kit/hillside.py): runs of battered rubble
## that hang from the floor line into the ground, the dressed band along the top where base
## shows, corner stones where two open walls meet, and on lanes a cellar door or barred vents.
## The same measurements as the drawn version above, so the rules have not changed.
## The materials for the hillside kit pieces, by slot name.
func _kit_km() -> Dictionary:
	if not mats.has("kit_stone"):                       # normally made with the first kit house
		for pair in [["kit_stone", Color(0.72, 0.69, 0.63)], ["kit_iron", Color(0.07, 0.07, 0.07)], ["kit_interior", Color(0.04, 0.035, 0.03)], ["kit_wood", Color(0.42, 0.31, 0.22)]]:
			var sm := StandardMaterial3D.new()
			sm.vertex_color_use_as_albedo = true
			sm.albedo_color = pair[1]
			sm.roughness = 0.9
			mats[pair[0]] = sm
	return {"Rubble": mats.get("rubble", flat_mat), "Stone": mats["kit_stone"], "Iron": mats["kit_iron"], "Interior": mats["kit_interior"], "Wood": mats["kit_wood"]}


func _kit_bases() -> void:
	Kit.ready()
	if not Kit.has("base_2400"):
		return
	var B: Dictionary = plots.cfg.hill.base
	var P: Dictionary = Kit.pieces["base_2400"]
	var pw: float = P.width
	var drop: float = P.drop
	var top_out: float = P.top_out
	var km := _kit_km()
	var many := {}                                      # "piece/node" -> transforms; drawn as one batch each
	var of_stone := [""]                                # M2: the stone of the house being drawn
	var own := [Color()]                                # H2: a Level 1 house's own number, floor height and light, for its batch
	var customs := {}
	var put := func(piece: String, node: String, xf: Transform3D) -> void:
		var key := piece + "/" + node + ("/" + str(of_stone[0]) if of_stone[0] != "" else "")
		if not many.has(key):
			many[key] = []
		many[key].append(xf)
		if str(of_stone[0]).begins_with("L1-"):
			if not customs.has(key):
				customs[key] = []
			customs[key].append(own[0])
	for h in plots.houses:
		if h.has("cottage"):                                    # v1.217: it brings its own base
			continue
		of_stone[0] = look_stone(h)
		var fy: float = h.floor_y
		var plain_base := false                              # H2: the wall's own stone carries on down, with no pale band
		var kmh := km
		if StoneRun.on("level1") and house_bare(h):
			var LH := Look.level1_house(int(h.get("seed", 0)))
			own[0] = Color(LH.r, fy, LH.k)
			of_stone[0] = "L1-%s-%d" % [look_stone(h), LH.which]
			plain_base = not bool(Look.level1.base_band)
			kmh = _stone_km(km, of_stone[0])
		var cnt: int = (h.local as Array).size()
		var rng := RandomNumberGenerator.new()
		rng.seed = int(h.seed) * 131 + 17
		var walls := []
		var shows := []                                 # per wall: base showing at its start and its end
		for i in cnt:
			var w := _wall(h, i)
			walls.append(w)
			shows.append([0.0, 0.0])
			if w.len < 0.3:
				continue
			var out3 := Vector3(w.out.x, 0, w.out.y)
			var x3 := Vector3.UP.cross(out3)            # the piece's own "along the wall"
			var lane: bool = w.face == "lane"
			var party: bool = w.face == "party"
			var lean: float = float(B.batter_lane) if lane else float(B.batter)
			var segs := maxi(1, int(ceil(float(w.len) / 1.0)))
			var hs := []
			var feet := []
			for k in segs + 1:
				var at: Vector2 = (w.p as Vector2).lerp(w.q, float(k) / segs)
				var g := _foot_y(at + (w.out as Vector2) * 0.45, w.face, fy)
				hs.append(fy - g)
				feet.append(g)
			shows[i] = [0.0 if party else float(hs[0]), 0.0 if party else float(hs[segs])]
			# the runs: as many as fit, all stretched alike, like bays
			var set_in: Vector2 = -(w.out as Vector2) * (top_out + 0.002 if plain_base and not party else 0.0)   # H2: flush with the wall above
			var n := maxi(1, int(round(float(w.len) / pw)))
			var sx := float(w.len) / (n * pw)
			for j in n:
				var k0 := int(floor(float(j) / n * segs))
				var k1 := mini(segs, int(ceil(float(j + 1) / n * segs)))
				var most := -99.0
				for k in range(k0, k1 + 1):
					most = maxf(most, hs[k])
				if most < -0.05 and not party:
					continue                            # the ground stands above the floor all along here
				var mid: Vector2 = (w.p as Vector2) + (w.dir as Vector2) * ((j + 0.5) / n * float(w.len)) + set_in
				var xf := Transform3D(Basis(x3 * sx, Vector3.UP, out3), _v3(mid, fy + (0.03 if plain_base else -0.004)))
				var names: Array = [P.party] if party else (P.lane_runs if lane else P.runs)
				put.call("base_2400", names[rng.randi() % names.size()], xf)
				if most > drop - 0.5:                   # a very tall base: a second run below the first
					put.call("base_2400", names[rng.randi() % names.size()], xf.translated(Vector3(0, -drop, 0) + out3 * (0.0 if party else minf(float(B.batter_max), lean * drop))))
				if most > float(B.band_from) and not party and not plain_base:
					put.call("base_2400", P.band, xf)
			if w.len < 3.0:
				continue
			if not lane:                                       # v1.168: a tall base facing away from the lanes (the valley side of a hillside house): barred vents high up
				if str(w.get("face", "")) == "party" or not B.has("back_vent_from"):
					continue
				var basis_b := Basis(x3, Vector3.UP, out3)
				var last_u := -INF
				for kb in segs:
					var hb: float = minf(hs[kb], hs[kb + 1])
					var ub := (float(kb) + 0.5) / segs * float(w.len)
					if hb < float(B.back_vent_from) or ub < 0.9 or ub > float(w.len) - 0.9 or ub - last_u < float(B.back_vent_every):
						continue
					var ctrb: Vector2 = (w.p as Vector2) + (w.dir as Vector2) * ub + set_in
					var vyb: float = fy - float(B.back_vent_below)
					var offb: float = top_out + minf(float(B.batter_max), lean * (fy - vyb))
					Kit.add(base_kit, "base_vent", "Vent", Transform3D(basis_b, _v3(ctrb + (w.out as Vector2) * offb, vyb)), kmh)
					last_u = ub
				continue
			# openings in a base that faces a lane: one cellar door where it is tall enough,
			# otherwise small vents
			var door_done := false
			var k := 0
			var basis := Basis(x3, Vector3.UP, out3)
			while k < segs:
				var hh: float = minf(hs[k], hs[k + 1])
				var u := (float(k) + 0.5) / segs * float(w.len)
				var ctr: Vector2 = (w.p as Vector2) + (w.dir as Vector2) * u + set_in
				var gy: float = maxf(feet[k], feet[k + 1])
				if not door_done and hh >= float(B.door_from) and u > 1.0 and u < float(w.len) - 1.0:
					var off: float = top_out + minf(float(B.batter_max), lean * (fy - gy))
					Kit.add(base_kit, "base_door", "Door", Transform3D(basis, _v3(ctr + (w.out as Vector2) * off, gy)), kmh)
					door_done = true
					_dbg.append("cellar %.0f,%.1f,%.0f,%.0f" % [ctr.x, gy + 1.0, ctr.y, rad_to_deg(atan2(w.out.x, w.out.y))])
					k += 3
					continue
				if hh >= float(B.vent_from) and hh < float(B.door_from) and u > 0.8 and u < float(w.len) - 0.8 and rng.randf() < float(B.vent_chance):
					var vy: float = gy + hh * 0.5 + 0.05
					var offv: float = top_out + minf(float(B.batter_max), lean * (fy - vy))
					Kit.add(base_kit, "base_vent", "Vent", Transform3D(basis, _v3(ctr + (w.out as Vector2) * offv, vy)), kmh)
					k += 3
					continue
				k += 1
		# corner stones where two open walls meet at an outward corner and base shows
		for i in cnt:
			var a: Dictionary = walls[i]
			var b: Dictionary = walls[(i + 1) % cnt]
			if a.len < 0.3 or b.len < 0.3 or a.face == "party" or b.face == "party":
				continue
			if (a.out as Vector2).dot(b.dir) > -0.2:
				continue                                # an inward corner, or nearly straight on
			if maxf(shows[i][1], shows[(i + 1) % cnt][0]) < 0.3:
				continue
			for pair in [[a, a.q, -(a.dir as Vector2)], [b, b.p, b.dir]]:
				var w: Dictionary = pair[0]
				var out3 := Vector3(w.out.x, 0, w.out.y)
				var x3 := Vector3.UP.cross(out3)
				var body: Vector2 = pair[2]              # the way the wall runs from the corner
				var plus := Vector2(x3.x, x3.z).dot(body) > 0.0
				var node := ("LaneQuoin" if w.face == "lane" else "Quoin") + ("A" if plus else "B")
				put.call("base_quoins", node, Transform3D(Basis(x3, Vector3.UP, out3), _v3(pair[1] - ((a.out as Vector2) + b.out) * (top_out + 0.002) * (1.0 if plain_base else 0.0), fy - 0.004)))
	_kit_batches(many, km, base_kit, customs)


## M2: the hillside materials in the colour of one stone (made once per stone).
var _stone_kms := {}
func _stone_km(km: Dictionary, origin: String) -> Dictionary:
	if not _stone_kms.has(origin) and origin.begins_with("L1-"):   # H2: "L1-<stone>-<which wall>"
		_stone_kms[origin] = Look.level1_base(km, origin.get_slice("-", 1), int(origin.get_slice("-", 2)))
	if not _stone_kms.has(origin):
		var t := Origins.tint(origin, float(Origins.cfg.looks.base_mix))
		var out := km.duplicate()
		for slot in ["Rubble", "Stone"]:
			var m: Material = (km[slot] as Material).duplicate()
			if m is ShaderMaterial:
				var was = m.get_shader_parameter("tint")
				var w: Color = Color(was.x, was.y, was.z) if was is Vector3 else (was if was is Color else Color(1, 1, 1))
				m.set_shader_parameter("tint", w * t)
			elif m is StandardMaterial3D:
				m.albedo_color = m.albedo_color * t
			out[slot] = m
		_stone_kms[origin] = out
	return _stone_kms[origin]


## Draw many copies of kit pieces, one batch per kind. many: "piece/node" -> [Transform3D].
func _kit_batches(many: Dictionary, km_all: Dictionary, parent: Node3D, customs := {}) -> void:
	for key in many:
		var km := km_all
		var piece: String = key.get_slice("/", 0)
		var node: String = key.get_slice("/", 1)
		var mesh := Kit.mesh(piece, node)
		if mesh == null:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = customs.has(key)
		mm.mesh = mesh
		mm.instance_count = many[key].size()
		for i in many[key].size():
			mm.set_instance_transform(i, many[key][i])
			if customs.has(key):
				mm.set_instance_custom_data(i, customs[key][i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		var slot := mesh.surface_get_material(0).resource_name if mesh.surface_get_material(0) else ""
		if key.get_slice_count("/") > 2:                    # M2: this batch is of one stone
			km = _stone_km(km, key.get_slice("/", 2))
		if km.has(slot):
			mmi.material_override = km[slot + "@Quoin" if piece == "base_quoins" and km.has(slot + "@Quoin") else slot]
		if mesh.get_surface_count() > 1:                    # more than one material: a copy with ours set on it
			if not _kit_copies.has(key):
				var copy: Mesh = mesh.duplicate()
				for si in copy.get_surface_count():
					var sm2 := mesh.surface_get_material(si)
					if sm2 and km.has(sm2.resource_name):
						copy.surface_set_material(si, km[sm2.resource_name])
				_kit_copies[key] = copy
			mm.mesh = _kit_copies[key]
			mmi.material_override = null
		parent.add_child(mmi)


## H2: a thin, uneven line of dirt, weeds and tufts where a Level 1 house stands on open ground. Never before a door, nor on
## paving, steps or a piazza. Laid again only when a house or a lane's surface changes.
var house_feet: Node3D
var _feet_sig := 0
func _draw_house_feet() -> void:
	var bare := []
	var piazzas := []
	for sv in services:
		if Towns.has_piazza(str(sv.kind)) and not sv.has("site"):
			piazzas.append(sv.at)
	if hill and show_houses and StoneRun.on("level1"):
		for h in plots.houses:
			if house_nodes.has(h.key) and not h.has("cottage") and house_bare(h):
				bare.append(h)
	var sig := hash([bare.map(func(h): return h.key), _lane_looks, piazzas])
	if house_feet != null and sig == _feet_sig:
		return
	_feet_sig = sig
	if house_feet != null:
		house_feet.queue_free()
	house_feet = Node3D.new()
	house_feet.name = "HouseFeet"
	add_child(house_feet)
	if bare.is_empty():
		return
	Look.level1_ready()
	var G: Dictionary = Look.level1.grass
	var B: Dictionary = plots.cfg.hill.base
	var solid := _beside_lanes(false)
	var foot := LaneStone.Foot.new(func(p: Vector2) -> float: return _ground_y(p))
	for h in bare:
		var info: Dictionary = (house_nodes[h.key] as Node).get_meta("info", {})
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([int(h.seed), "grass"])
		for i in (h.local as Array).size():
			var w := _wall(h, i)
			if w.len < 1.0 or w.face == "party":
				continue
			var gaps := []                                       # along the wall: where a door is, and its step
			if i < (info.get("walls", []) as Array).size():
				for bay in info.walls[i].bays:
					if bay.ground in ["door", "archdoor"] or int(bay.get("door_floor", 0)) > 0:
						gaps.append(float(bay.u))
			var n := maxi(1, ceili(float(w.len) / 0.6))
			var run := PackedVector2Array()
			for k in n + 1:
				var u := float(w.len) * k / n
				var at: Vector2 = (w.p as Vector2).lerp(w.q, float(k) / n)
				var show := maxf(0.0, float(h.floor_y) - _ground_y(at + (w.out as Vector2) * 0.45))
				var lean: float = float(B.batter_lane) if w.face == "lane" else float(B.batter)
				at += (w.out as Vector2) * minf(float(B.batter_max), lean * show)
				var ok := rng.randf() > float(G.gaps) and _foot_open(at + (w.out as Vector2) * 0.4, solid, piazzas)
				for g: float in gaps:
					ok = ok and absf(u - g) > float(G.door)
				if ok:
					run.append(at)
				if (not ok or k == n) and not run.is_empty():
					if run.size() > 1:
						var t := (run[1] - run[0]).normalized()
						foot.along(run, 1.0 if Vector2(t.y, -t.x).dot(w.out) > 0.0 else -1.0)
					run = PackedVector2Array()
	var sw := StoneWall.new(7)
	foot.commit(house_feet, sw, StoneWall.tint(Origins.colour(Origins.of_island("Capraia"))))
	sw.commit(house_feet)


## Whether the ground here is open earth: no paved lane or apron, no other house, no piazza and no dug yard.
func _foot_open(p: Vector2, solid: Dictionary, piazzas: Array) -> bool:
	if cut_at(p) or _paved_beside(solid, p):
		return false
	var ns := plots.nearest_sample(p)
	if ns[0] >= 0 and ns[2] < 4.5 and _lane_looks.has(ns[0]):
		var L: PackedInt32Array = _lane_looks[ns[0]]
		if not L.is_empty() and L[mini(ns[1], L.size() - 1)] > 0:
			return false
	for z: Vector2 in piazzas:
		if p.distance_to(z) < 40.0 and p.distance_to(z) <= Towns.rim(z, (p - z).angle()) + 0.4:
			return false
	return true


## What shows a plot's use from the lane (v1.29): a striped awning over each shop front and a
## hanging sign; a sign board over a workshop arch.
func _draw_dressing() -> void:
	var mb := MeshBuilder.new()
	if show_houses and Uses.on:
		var P: Dictionary = plots.cfg.palette
		var cream := Color(0.93, 0.90, 0.82)
		for h in plots.houses:
			if h.use == "home" or not house_nodes.has(h.key) or not (house_nodes[h.key] as Node).has_meta("info"):
				continue
			var info: Dictionary = house_nodes[h.key].get_meta("info")
			if (info.walls as Array).is_empty():
				continue
			var w := _wall(h, 0)
			var out: Vector2 = w.out
			var dir: Vector2 = w.dir
			var out3 := Vector3(out.x, 0, out.y)
			var dir3 := Vector3(dir.x, 0, dir.y)
			var basis := Basis(dir3, Vector3.UP, out3)
			var fy: float = h.get("floor_y", 0.0)
			var sc: Array = P.shutters[h.shutter]
			var stripe := Color(sc[0], sc[1], sc[2]).lerp(Color(0.75, 0.2, 0.15), 0.35 if int(h.seed) % 3 == 0 else 0.0)
			var first := true
			_dbg.append("%s %.0f,%.1f,%.0f,%.0f" % [h.use, h.m.x, fy + 2.0, h.m.y, rad_to_deg(atan2(out.x, out.y))])
			for bay in info.walls[0].bays:
				var at: Vector2 = (w.p as Vector2) + dir * float(bay.u)
				if bay.ground == "shop":
					var bw: float = float(bay.w) - 0.3
					var n := 7
					for k in n:
						var u0 := -bw * 0.5 + bw * k / n
						var u1 := -bw * 0.5 + bw * (k + 1) / n
						var c := stripe if k % 2 == 0 else cream
						var a0 := _v3(at + dir * u0 + out * 0.08, fy + 2.82)
						var a1 := _v3(at + dir * u1 + out * 0.08, fy + 2.82)
						var b0 := _v3(at + dir * u0 + out * 1.0, fy + 2.42)
						var b1 := _v3(at + dir * u1 + out * 1.0, fy + 2.42)
						mb.quad("cloth", a0, a1, b1, b0, (out3 * 0.4 + Vector3.UP).normalized(), c)
						mb.quad("cloth", b0, b1, b1 + Vector3(0, -0.2, 0), b0 + Vector3(0, -0.2, 0), out3, c.darkened(0.08))
					if first:                                 # one hanging sign per shop, by its first shop bay
						var sp := _v3(at + dir * (float(bay.w) * 0.5) + out * 0.42, fy + 3.25)
						mb.box("stone", sp + out3 * -0.2 + Vector3(0, 0.26, 0), Vector3(0.03, 0.03, 0.7), basis, Color(0.1, 0.1, 0.1))
						mb.box("wood", sp, Vector3(0.05, 0.42, 0.6), basis, stripe.darkened(0.25))
						mb.box("wood", sp, Vector3(0.07, 0.3, 0.46), basis, cream)
						first = false
				elif bay.ground == "boat" and h.use == "workshop":
					mb.box("wood", _v3(at + out * 0.1, fy + 2.9), Vector3(1.5, 0.34, 0.05), basis, Color(0.30, 0.24, 0.18))
					mb.box("wood", _v3(at + out * 0.115, fy + 2.9), Vector3(1.36, 0.22, 0.05), basis, cream.darkened(0.12))
	dress_mi.mesh = mb.commit(mats)


## S1 (v1.316): a thin mark lying on the ground from a to b. In short pieces, each level across, and left out where the
## ground steps (a piazza's edge, a lane's wall): one long strip with its two edges at different heights stood up there
## as a plain white slab.
func _ground_line(mb: MeshBuilder, a: Vector2, b: Vector2, half: float, lift: float, col: Color) -> void:
	var L := a.distance_to(b)
	if L < 0.01:
		return
	var n := Vector2(-(b - a).y, (b - a).x).normalized() * half
	var cnt := maxi(1, ceili(L / 0.5))
	var y0 := height(a.x, a.y)
	for i in cnt:
		var p := a.lerp(b, float(i) / cnt)
		var q := a.lerp(b, float(i + 1) / cnt)
		var y1 := height(q.x, q.y)
		var low := minf(height(p.x - n.x, p.y - n.y), height(q.x + n.x, q.y + n.y))
		var top := maxf(height(p.x - n.x, p.y - n.y), height(q.x + n.x, q.y + n.y))
		if maxf(absf(y1 - y0), top - low) < 0.75 * L / cnt:
			mb.quad("preview", _v3(p - n, y0 + lift), _v3(p + n, y0 + lift), _v3(q + n, y1 + lift), _v3(q - n, y1 + lift), Vector3.UP, col)
		y0 = y1


## While the town grows (v1.34): the plots nobody has built on yet, as pale outlines.
func _draw_empty() -> void:
	var mb := MeshBuilder.new()
	var plain := Color(1.0, 0.97, 0.88, 0.55)
	Play.ready()
	var yes: Array = Play.cfg.approve.colour
	var zd := zd_on()
	for h in _empty:
		if zd and (h.has("zone") or (h.has("of_pid") and str(h.of_pid).begins_with("zone:"))) and not Play.is_approved(h):
			continue                                            # plot drawing: a planned house is drawn with its zone
		var q: Array = h.poly
		var cc: Vector2 = h.c
		var col := plain
		if Play.on:
			var own: Dictionary = _usable[int(h.owner)] if h.kind == "annex" and h.has("owner") and int(h.owner) < _usable.size() else h
			if Play.is_approved(own):                        # approved, waiting for a family: filled
				col = Color(yes[0], yes[1], yes[2], 0.95)
				for k in range(1, q.size() - 1):
					mb.tri("preview", _g3(q[0], 0.08), _g3(q[k], 0.08), _g3(q[k + 1], 0.08), Vector3.UP, Color(yes[0], yes[1], yes[2], float(yes[3])))
		for k in q.size():
			var a: Vector2 = (q[k] as Vector2) + (cc - q[k]).normalized() * 0.25
			var b: Vector2 = (q[(k + 1) % q.size()] as Vector2) + (cc - q[(k + 1) % q.size()]).normalized() * 0.25
			_ground_line(mb, a, b, 0.07, 0.1, col)
	empty_mi.mesh = mb.commit({"preview": preview_mat})
	empty_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	empty_mi.visible = show_houses or view == "boxes"
	_draw_edit()                                              # plan G1: the picked plots follow
	_draw_water()                                           # W1: the marking follows the plan


## A family arrives every so often while growth is on (growth.gd keeps the count).
func _process(delta: float) -> void:
	_frame_time(delta)
	_some_steps()
	if tool == "zone":                                        # plot drawing: widths and buttons follow the camera
		_zd_watch_camera()
	if _paint_dragging and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		paint_flush()                                         # F1: let go outside the window
	if Play.on:
		_play_tick(delta)
		boat_ways().look()                                     # E3
		_sail_boats()
		_sail_trade_ships()
		_sail_route_boats()
		_sail_voyages()
		_sail_outposts()
		_draw_courses()
		_build_sites(delta)
		_draw_moored(delta)                                    # overnight 3
		_draw_found_hints()                                    # overnight 4
		MapLayers.set_quiet(tool == "select")                  # v1.282: the clean view
		_apply_layers()                                        # overnight 5
		track_view.sync(delta)                                 # plan T3
	if water_shown() and _hover_ok and game_ui and _hover.distance_to(_water_hover) > 1.0:   # W1: the hover line follows the mouse, a metre at a time
		_water_hover = _hover
		var wt := tool_hint()
		if game_ui.strip_hint.text != wt:
			game_ui.strip_hint.text = wt
		return
	if not Growth.on or Growth.interval() <= 0.0 or Growth.families >= Growth.room:
		return
	_grow_t += delta
	if _grow_t >= Growth.interval():
		_grow_t = 0.0
		if Households.on and not Households.family_arrives(Growth.families, float(hh.get("wealth", 0.0))):
			return                                              # nobody comes while needs go unmet (v1.54)
		Growth.families += 1
		refresh(false)


## The game's clock (v1.58): a family arrives when its wait is up, if an approved plot has room.
## The wait follows how well the families already there are served (play.gd).
func _play_tick(delta: float) -> void:
	var speed := float(Play.cfg.arrivals.speeds.get(Growth.speed, 1.0))
	works_tick(delta * speed / float(Coin.cfg.rent.every_seconds))   # U1: the builders work by the game's clock
	if not (Coin.clock + delta * speed >= float(Coin.cfg.rent.every_seconds)):
		live_tick(false)                                      # L2: the live fish's hours move on
	if Coin.day_due(delta * speed):                           # rent day (v1.60): every town does its own sums (F1)
		FreezeLog.cause("end of day")
		for tid in Towns.ids():
			var b := Towns.book(tid)
			b.kept = []
			for s in services:
				if int(s.get("town", 0)) == tid and not s.has("site"):
					b.kept.append(str(s.kind))
			Coin.rent_day(fams_by.get(tid, []), tid)
			stone_day(tid, int(b.stock.get("stone", 0)))          # M1: (before the day's stone goes in) what the quarries made is of their own quarry
			Trades.day(trade_by.get(tid, {}), tid)                # the quarries' stone goes into that town's stock (A1)
			lime_day(tid)                                         # M4: the kilns burn
			works_day(tid)                                        # S1: the mills grind
			boatyard_day(tid)                                     # S3: the boatwrights work
			Origins.settle_book(b)
			Founding.eat(b, int(_stock_fed.get(tid, 0)))          # the settlers' own food goes down (T2)
			var ship_said := trade_post_day(tid)                  # J6: the trade post puts unsold goods by; the ship may call
			if ship_said != "":
				ship_note = ship_said
			var going := Approval.day(b, float(approval_by.get(tid, {}).get("score", 50)), Play.families(tid))   # G6: very low approval, days running
			for k in going:
				if family_leaves(tid):
					left_note = "A family has left %s: approval has been under %d%% for %d days." % [str(b.name) if str(b.name) != "" else "the town", int(Approval.cfg.leave_below), int(b.low_days)]
		live_tick(true)                                       # L2: a new day for the live fish
		if bool(Play.cfg.get("autosave", true)):                # v1.141: the game is saved every rent day
			var _fa := Time.get_ticks_usec()
			SaveGame.save(self, "auto")
			FreezeLog.part("autosave", _fa)
		var route_said := routes_day()                         # J4: the player's boats carry goods between towns
		if route_said != "" or ship_note != "":
			FreezeLog.cause("a ship or route's news")
		if route_said != "" and ship_note == "":
			ship_note = route_said
		var ab := Towns.book()
		note = "Rent day%s: %d coin came in, %d went on upkeep." % [(" in " + str(ab.name)) if Towns.ids().size() > 1 else "", int(ab.last_rent), int(ab.last_upkeep)]
		var told := sites_day()
		if ship_note != "":
			told = ship_note
			ship_note = ""
			refresh(false)
		var landed := voyages_day()                               # J3: boats that land today
		if landed != "":
			told = landed
		var charted := charts_day()                               # X3: exploring boats reach an island
		if charted != "" and told == "":
			told = charted
		var camps := outposts_day()                               # J5: the outposts' boats come home
		if camps != "" and told == "":
			told = camps
		if left_note != "":
			told = left_note
			left_note = ""
			refresh(false)
		if told != "":
			note = told
			if game_ui:
				game_ui.toast(told)
		for ktid in Towns.ids():                                # issue 19: what is left keeps until it spoils
			if trade_by.has(ktid):
				Keeping.day(Towns.book(ktid), (trade_by[ktid] as Dictionary).get("goods", {}), shipped_today(ktid))
		records_day()                                           # P1: every town writes the day down
		if bool(Play.cfg.get("day_turn", true)):                # K1: every family's day is worked out again each rent day
			var keep_note := note                                 # (it used to wait for an arrival or a new building)
			refresh(false)
			note = keep_note
		_households_panel()
		_status()
	_cam_t += delta
	if _cam_t > 0.4:
		_cam_t = 0.0
		_follow_camera()
	var coming := {}                                          # each town has its own arrival clock (F1)
	var second := false
	for tid in Towns.ids():
		if speed <= 0.0:                                         # C1 (v1.354): paused: the wait for the next family stands still. (It began again: who paused every few minutes, to draw plots, got no families at all.)
			break
		var b := Towns.book(tid)
		var wait := Approval.arrival_seconds(Play.families(tid), float(approval_by.get(tid, {}).get("score", 50)), Growth.speed) * Towns.effect("arrival_wait_factor", tid)   # G6: approval sets the pace; G8: perks
		if wait <= 0.0 or int(Play.room_by.get(tid, 0)) <= 0:
			b.grow_t = 0.0
			continue
		second = second or int(float(b.grow_t) + delta) != int(float(b.grow_t))
		b.grow_t = float(b.grow_t) + delta
		if float(b.grow_t) >= wait:
			b.grow_t = 0.0
			coming[tid] = 1
	if not coming.is_empty():
		arrive(coming)
	elif second:
		_households_panel()                                    # the countdown, once a second


## Families arrive now: {town id: how many} (the clock, or a scripted game).
func arrive(coming: Dictionary) -> void:
	FreezeLog.cause("a family arriving")
	if Towns.on:                                              # G7: each new home costs the town stone and wood
		var can := {}
		for tid in coming:
			var n := 0
			for k in int(coming[tid]):
				var cost := Towns.trim(Play.home_cost(Play.families(tid) + int(Play.waiting_by.get(tid, 0)) + n), tid)
				var home_parts := Origins.spend(Towns.book(tid), int(cost.get("stone", 0))) if Play.can_pay_goods(cost, Towns.book(tid).stock) else {}   # M1
				if not Play.pay_goods(cost, Towns.book(tid).stock):
					home_short[tid] = Play.home_short(cost, Towns.book(tid).stock)
					break
				if Origins.on and int(cost.get("stone", 0)) > 0:      # the next house to go up in this town is of this stone
					var hq: Array = Towns.book(tid).get("home_stone", [])
					hq.append(Origins.main(home_parts))
					Towns.book(tid)["home_stone"] = hq
				for g in cost:
					Records.note(tid, g, "homes", int(cost[g]))
				home_short.erase(tid)
				n += 1
			if n > 0:
				can[tid] = n
		coming = can
		if coming.is_empty():
			_status()
			return
	_arrivals = coming
	_arrive_refresh = true
	refresh(false)
	_arrive_refresh = false


## Coin, rent and the goal, for the panel (v1.60).
func coin_lines() -> String:
	return Coin.panel(shown_fams(), float(Play.cfg.arrivals.speeds.get(Growth.speed, 1.0)))


## The words on the Place button: what it places and, in the game, what that costs.
func place_text() -> String:
	var t := str(Households.cfg.services[place_kind].name)
	if Play.on:
		t += " (%s)" % Coin.price(place_kind)
	return t


## Free places and waiting families of the shown town (F1).
func shown_room() -> int:
	return int(Play.room_by.get(Towns.active, 0)) if Towns.books.size() > 1 else Play.room


func shown_waiting() -> int:
	return int(Play.waiting_by.get(Towns.active, 0)) if Towns.books.size() > 1 else Play.waiting


## What the game says about wood and stone, for the hover panels (A1).
func wood_lines() -> String:
	var trade := shown_trade()
	if trade.is_empty() or not trade.has("goods") or not wood_rules():
		return ""
	var W: Dictionary = trade.goods.get("wood", {})
	var t := "Wood: %d woodcutter famil%s, wood for %d families" % [int(W.makers), "y" if int(W.makers) == 1 else "ies", int(W.caught)]
	if int(W.makers) > 0:
		t += "\n  burnt at home %d, taken from the store %d, left over %d" % [int(W.own), int(W.sold), int(W.left) + int(W.no_stall)]
		if int(W.no_stall) > 0:
			t += "\n  wood for %d has no wood store in carrying reach" % int(W.no_stall)
	else:
		t += "\n  Choose Functions and make a house near the woods a woodcutter family; build a wood store for them to fill."
	return t


func stone_lines() -> String:
	var trade := shown_trade()
	var per := int(trade.get("made", {}).get("stone", 0))
	var t := "Stone\nIn %s stock: %d\nCut every rent day: %d" % [(str(Towns.book().name) + "'s") if Towns.books.size() > 1 else "the town's", int(Trades.stock.get("stone", 0)), per]
	if per == 0:
		t += "\nChoose Functions and make a house near a stone spot a quarry family."
	if (trade.get("stores", []) as Array).is_empty():
		t += "\nWith no store house the town keeps only a heap of %d." % int(Trades.cfg.stores.loose_stone)
	t += "\nStone is needed for the chapel and for founding another town. Each town has its own stock."
	return t


## Log piles and stone stacks by the doors of woodcutters and quarry families (A1).
func _draw_trade_props() -> void:
	if trade_props == null:
		trade_props = Node3D.new()
		trade_props.name = "TradeProps"
		add_child(trade_props)
	for c in trade_props.get_children():
		c.queue_free()
	trade_props.visible = show_houses and view != "boxes"
	if not Play.on:
		return
	var P: Dictionary = Trades.cfg.get("props", {})
	for h in plots.houses:
		var use := str(h.get("use", "home"))
		if h.kind == "annex" or not P.has(use):
			continue
		var along: Vector2 = ((h.b as Vector2) - (h.a as Vector2)).normalized()
		var outv := Vector2(-along.y, along.x)
		if outv.dot((h.m as Vector2) - (h.a as Vector2)) > 0.0:
			outv = -outv                                        # away from the house, towards the lane
		var p: Vector2 = (h.a as Vector2) + along * float(P[use].along) + outv * float(P[use].out)
		var y := float(h.get("floor_y", 0.0)) if hill else 0.0
		if bool(P[use].get("face", false)):                    # G3: a piece made to stand flat against the wall, looking out (the cellar door)
			PropKit.add(trade_props, str(P[use].prop), Vector3(p.x, y, p.y), rad_to_deg(atan2(outv.x, outv.y)))
			continue
		PropKit.add(trade_props, str(P[use].prop), Vector3(p.x, y, p.y), rad_to_deg(atan2(along.x, along.y)) + 90.0)


## What the game says about fish, for the panel.
func fish_lines() -> String:
	var trade := shown_trade()
	if trade.is_empty():
		return ""
	var boats := 0
	for id in trade.boats:
		boats += int(trade.boats[id])
	var quiet := int(trade.get("goods", {}).get("fish", {}).get("own_quiet", 0))   # F1: the fishers' own families, fed first and not counted
	var t := "\nFish: %d boat%s, catch feeds %d%s" % [boats, "" if boats == 1 else "s", int(trade.caught) - quiet, "" if quiet == 0 else " besides the fishers' own %d famil%s" % [quiet, "y" if quiet == 1 else "ies"]]
	if boats > 0:
		t += "\n  %ssold %d, left over %d" % ["" if quiet > 0 else "eaten by the fishers %d, " % int(trade.eaten_at_home), int(trade.sold), int(trade.left) + int(trade.no_stall)]
		if int(trade.no_stall) > 0:
			t += "\n  %d has no fish stall in carrying reach" % int(trade.no_stall)
	var k := 0
	for st in trade.stalls:
		if str(st.get("good", "fish")) != "fish":
			continue
		k += 1
		t += "\n  stall %d: %s, fish for %d, sold %d" % [k, "seller from a plain home" if st.seller != "" else "NO SELLER (needs a plain home in reach)", int(st.stock), int(st.sold)]
		if int(st.get("brought", 0)) > 0:
			t += " (%d of it brought by boat from another town)" % int(st.brought)
	if boats == 0 and k == 0:
		t += "\n  Choose a function: make a house near the shore a fishing family."
	return t


## A food other than fish, for the panels (G1): who makes it, what it feeds, its stalls.
## "" when the town has neither makers nor a stall for it. Words from trades.json goods.
func good_lines(good: String) -> String:
	var trade := shown_trade()
	if trade.is_empty() or not trade.get("goods", {}).has(good):
		return ""
	var G: Dictionary = trade.goods[good]
	var W: Dictionary = Trades.cfg.goods[good]
	var stalls := []
	for st in trade.stalls:
		if str(st.get("good", "")) == good:
			stalls.append(st)
	if int(G.makers) == 0 and stalls.is_empty():
		return ""
	var t := "%s: %d %s%s, enough for %d" % [str(W.name).capitalize(), int(G.makers), str(W.maker), "y" if int(G.makers) == 1 else "ies", int(G.caught)]
	if bool(W.get("kept", false)):                            # S4: a good that keeps is sold from the town's stock
		t = "%s: sold from the town's stock (%d put out today, %d sold, %d kept back)" % [str(W.name).capitalize(), int(G.sold) + int(G.get("kept_back", 0)), int(G.sold), int(G.get("kept_back", 0))]
	if int(G.makers) > 0:
		t += "\n  %s %d, sold %d, left over %d" % [str(W.verb), int(G.own), int(G.sold), int(G.left) + int(G.no_stall)]
		if int(G.no_stall) > 0:
			t += "\n  %d has no %s in carrying reach" % [int(G.no_stall), str(W.place)]
	for k in stalls.size():
		t += "\n  stall %d: %s, %s for %d, sold %d" % [k + 1, "seller from a plain home" if stalls[k].seller != "" else "NO SELLER (needs a plain home in reach)", str(W.name), int(stalls[k].stock), int(stalls[k].sold)]
	for tr in Trades.cfg.trades:                              # G4: a workshop and what it works with
		if tr == "about" or str(Trades.cfg.trades[tr].get("good", "")) != good or not Trades.cfg.trades[tr].has("uses"):
			continue
		var U: Dictionary = Trades.cfg.trades[tr].uses
		t += "\n  uses %d %s a family each day; the town has %d" % [int(U.each), str(U.good), int(shown_stock().get(U.good, 0))]
		if int(trade.get("idle", {}).get(tr, 0)) > 0:
			t += "\n  %d famil%s idle: NO %s" % [int(trade.idle[tr]), "y" if int(trade.idle[tr]) == 1 else "ies", str(U.good).to_upper()]
	return t


## The shown town's stock of stored goods.
func shown_stock() -> Dictionary:
	return Towns.book().stock if Towns.on else Trades.stock


## Wine and the other goods that are not food (G3 on), one after another.
func other_goods_lines() -> String:
	var t := ""
	for g in Trades.cfg.goods:
		if g != "about" and str(Trades.cfg.goods[g].get("need", "")) != "food" and Trades.cfg.goods[g].has("maker") and good_lines(g) != "":
			t += ("\n" if t != "" else "") + good_lines(g)
	return t


## Every food but fish, one after another (G1 on).
func other_food_lines() -> String:
	var t := ""
	for g in Trades.cfg.goods:
		if g != "about" and g != "fish" and str(Trades.cfg.goods[g].get("need", "")) == "food" and good_lines(g) != "":
			t += ("\n" if t != "" else "") + good_lines(g)
	return t


var main_version := ""                  # Q1: the game's version label, for the freeze log (main.gd sets it)
var house_fn := {}                       # F3: house id -> its function, for the upgrade's boat requirements


## F3 (v1.213): what a house of this function needs, for its boats, to move up to `level` in town `tid`:
## [{"key", "words", "met"}], [] if nothing (trades.json fleet.upgrade).
func fleet_needs(tid: int, function: String, level: int) -> Array:
	var U: Dictionary = Trades.fleet_upgrade(function, level)
	if U.is_empty():
		return []
	var W: Dictionary = Trades.cfg.trades[function].fleet.words
	var out := []
	if U.has("free"):
		var kind := str(U.free)
		var spare: int = Boatyard.spare(boat_book(tid), kind, boats_used(tid)) if Boatyard.on else 1
		out.append({"key": "free", "met": spare > 0, "words": (str(W.free_ok) if spare > 0 else str(W.free)) % maxi(0, spare)})
	if bool(U.get("boatyard", false)):
		var has := services.any(func(sv): return str(sv.kind) == "boatyard" and int(sv.get("town", 0)) == tid and not sv.has("site"))
		out.append({"key": "boatyard", "met": has, "words": str(W.boatyard_ok) if has else str(W.boatyard)})
	if U.has("berth") and berths_on and land == "island":
		var B := berths_of(tid)
		var need := Routes.depth_need(str(U.berth))
		var deep := int(B.by.get(str(U.berth), 0)) > 0
		out.append({"key": "berth", "met": deep, "words": (str(W.berth_ok) % Routes._m(float(B.deepest))) if deep else (str(W.berth) % [Routes._m(need), Routes._m(float(B.deepest))])})
	return out


## F3: what the boatyard charges for the boat this upgrade builds: {"wood": n, "coin": n}, or {}.
func fleet_cost(function: String, level: int) -> Dictionary:
	var U: Dictionary = Trades.fleet_upgrade(function, level)
	if not U.has("build") or not Boatyard.on:
		return {}
	var C: Dictionary = Boatyard.cfg.build.get(str(U.build), {})
	return {"wood": int(C.get("wood", 0)), "coin": int(C.get("coin", 0))}


## F3: after a house of this function moved up to `level`: the town's old boats that go with it, for good.
func fleet_upgraded(tid: int, function: String, level: int) -> void:
	var U: Dictionary = Trades.fleet_upgrade(function, level)
	for k in U.get("vanish", {}):
		if Boatyard.on:
			Boatyard.add(boat_book(tid), str(k), -int(U.vanish[k]))


## F3: a house of this function drops from level `from` to `to`: the boats follow (a leudo it no longer
## has becomes a gozzo of the town's, for free). Returns {kind: boats given to the town}.
func fleet_dropped(tid: int, function: String, from: int, to: int) -> Dictionary:
	var a: Dictionary = Trades.fleet_of(function, from).get("boats", {})
	var b: Dictionary = Trades.fleet_of(function, to).get("boats", {})
	var given := {}
	if a.is_empty():
		return given
	var into: Dictionary = Trades.cfg.trades[function].fleet.get("drop", {}).get("turns_into", {})
	for k in a:
		var gone := int(a[k]) - int(b.get(k, 0))
		if gone > 0 and into.has(k):
			given[str(into[k])] = int(given.get(str(into[k]), 0)) + gone
	for k in given:
		if Boatyard.on:
			Boatyard.add(boat_book(tid), str(k), int(given[k]))
	return given


## F3: a house drops one level (no rule of the game does this yet; a test and Test tools can). "" or why not.
func drop_house_level(id: String) -> String:
	var hl: int = households.house_level_of(id)
	if hl <= 1:
		return "This house is at level 1."
	var tid := int(house_town.get(id, 0))
	households.house_levels[id] = hl - 1
	fleet_dropped(tid, str(house_fn.get(id, "home")), hl, hl - 1)
	refresh(false)
	return ""


## G7: a house gains a storey with each level its families reach. U1 (v1.222): worked out again right after the
## families' look, so a house that has just moved up shows its new height in the same refresh, not the next one.
var _floors_base := {}                       # U1: a house's storeys before its level was added (plot id -> floors)
func _level_floors() -> void:
	var per := int(Play.cfg.levels_show.storey_per_level)
	if per <= 0:
		return
	for h in plots.houses:
		if h.kind == "annex":
			continue
		var id := house_id(h)
		var lv := int(hh.get("house_level", {}).get(id, 1))
		if households != null and Households.ladder():
			lv = int(households.house_level_of(id))
		if not h.has("floors_base"):
			h["floors_base"] = int(h.floors)
		h["level"] = lv
		if bool(Play.cfg.levels_show.get("level_is_storeys", false)):   # H1: house level = storeys minus 1
			h.floors = mini(lv + 1, int(Play.cfg.levels_show.max_floors))
		else:
			h.floors = mini(int(h.floors_base) + (lv - 1) * per, maxi(int(h.floors_base), int(Play.cfg.levels_show.max_floors)))
		if lv >= int(Households.cfg.shows.get("grand_from", 99)):
			h["grand"] = true


## L2 (v1.223): the daily sum's fish meals are replaced by the live ones: a family has fish when it ate fish from
## its larder at the last meal. Every other food the day's sum gave it stays. Tuna stays on the daily sum.
func _live_join(tid: int, w: Dictionary) -> void:
	var T: Dictionary = LiveFish.towns.get(tid, {})
	var fed: Dictionary = LiveFish.fed(T) if not T.is_empty() else {}
	w["fish_sum"] = (w.had.get("fish", {}) as Dictionary).duplicate()   # L6: whom the daily sum would have given fish: they shop first
	if NewTime.on:
		w["sum_had"] = w.had.duplicate(true)                    # T5: whom the daily sum gave each food (they may walk further for it)
	w.had["fish"] = {}
	if NewTime.on:                                            # T5: every food is live: what each family ate at sunrise
		var ate: Dictionary = T.get("ate_food", {}) if not T.is_empty() else {}
		var live_goods := {"fish": true}                         # only foods that really have live sources here today
		for L in (T.get("plan", {}).get("landings", []) if not T.is_empty() else []):
			live_goods[str(L.get("good", "fish"))] = true
		for g in NewTime.foods():
			if live_goods.has(str(g)):
				w.had[str(g)] = {}
		for fk in fed:
			var g := str(ate.get(fk, "fish"))
			if not w.had.has(g):
				w.had[g] = {}
			w.had[g][str(fk)] = str(LiveFish.cfg.words.get("source", "fish from the larder")).replace("fish", Trades.cfg.goods.get(g, {}).get("name", g) if Trades.cfg.goods.get(g, {}) is Dictionary else g)
	else:
		for fk in fed:
			w.had.fish[str(fk)] = str(LiveFish.cfg.words.get("source", "fish from the larder"))
	var food := {}
	for g0 in w.had:
		for fk in w.had[g0]:
			if fed.has(fk) and (g0 == "fish" or NewTime.on):
				food[str(fk)] = w.had[g0][fk]
	for g in w.had:
		if str(g) == "fish" or str(Trades.cfg.goods.get(g, {}).get("need", "")) != "food":
			continue
		for fk in w.had[g]:
			if not food.has(fk):
				food[fk] = w.had[g][fk]
				if RealCarry.on and not T.is_empty():             # fish only: this family ate another food, from the daily sum: it is not hungry
					(T.get_or_add("ate_food", {}) as Dictionary)[str(fk)] = str(g)
					(T.get_or_add("hungry", {}) as Dictionary).erase(str(fk))
			if RealCarry.on and not T.is_empty():
				(T.get_or_add("spare", {}) as Dictionary).erase(str(fk))   # nor is it on its last crate of food
	w.supplied["food"] = food
	w.fed = food


## L2: the day's plan for the live fish of a town, from what the daily sum decided (trade_by) and the town as it
## stands: where each boat lands and where its catch goes, which stalls each store house serves, which stall each
## family shops at, and the carriers. Ways are found along the lanes (track_way) and remembered until they change.
func live_plan(tid: int) -> Dictionary:
	var w: Dictionary = trade_by.get(tid, {})
	var plan := {"landings": [], "links": [], "shoppers": [], "carriers": {"mule": 0, "cart": 0, "porter": 0}, "places": [], "fallback": {}}
	if w.is_empty():
		return plan
	var idx := []
	var svs := []
	for i in services.size():
		if int(services[i].get("town", 0)) == tid:
			idx.append(i)
			svs.append(services[i])
	var key_of := func(kind: String, si: int) -> String: return "%s:%d" % [kind, int(idx[si]) if si >= 0 and si < idx.size() else -1]
	var at_key := {}
	var at_of := {}
	for h in plots.houses:
		if str(h.get("kind", "")) != "annex":
			at_of[house_id(h)] = h.m
	var eff := func(a: Vector2, b: Vector2) -> float:
		var p := track_way(a, b)
		var ys := PackedFloat32Array()
		for q in p:
			ys.append(maxf(0.0, height(q.x, q.y)))
		return Track.effort_of(p, ys)
	var stalls: Array = w.get("stalls", [])
	var fish_stalls := []
	for st in stalls:
		if str(st.good) == "fish" and int(st.service) < idx.size():
			var k: String = key_of.call("stall", int(st.service))
			plan.places.append(k)
			at_key[k] = services[idx[int(st.service)]].at
			fish_stalls.append(k)
	for so in w.get("stores", []):
		if int(so.service) < idx.size():
			var k: String = key_of.call("store", int(so.service))
			plan.places.append(k)
			at_key[k] = services[idx[int(so.service)]].at
			for gk in so.get("gave", {}):
				var kk := int(str(gk).get_slice("/", 1))
				if str(gk).get_slice("/", 0) == "fish" and kk < stalls.size():
					var sk: String = key_of.call("stall", int(stalls[kk].service))
					if at_key.has(sk):
						plan.links.append({"from": k, "to": sk, "eff": eff.call(at_key[k], at_key[sk]), "cart": true, "goods": ["fish"]})
	for k in fish_stalls:                                     # a stall that goes: the nearest other one takes what was on its way
		var best := ""
		var bd := INF
		for o in fish_stalls:
			if o != k and (at_key[o] as Vector2).distance_to(at_key[k]) < bd:
				bd = (at_key[o] as Vector2).distance_to(at_key[k])
				best = o
		if best != "":
			plan.fallback[k] = best
	LiveFish.ready()
	var H := harbour_cfg()
	var set_aside := int(w.get("goods", {}).get("fish", {}).get("set_aside", 0))
	var first := true
	if HarbourMaster.on() and land == "island":
		moorings().refresh()
	var taken := {"used": berths_of(tid).used}                  # L3: route and outpost boats have first claim on the berths
	for tr in w.get("trips", []):
		if str(tr.good) != "fish" or not at_of.has(str(tr.id)):
			continue
		var hid := str(tr.id)
		var to: String = key_of.call("store" if tr.has("store") else "stall", int(tr.get("store", tr.get("stall", -1))))
		var dv := deliver_key(hid)                               # RC4: the player's choice of drop-off, if it is still there
		if dv != "" and plan.places.has(dv):
			to = dv
		var park := _live_park(hid, at_of[hid], at_key.get(to, null), tid, eff, taken)   # L3: anchored, a ramp or a berth: the quickest to the drop-off
		var land: Vector2 = park.get("at", at_of[hid])
		var own := []
		for m in w.get("makers", []):
			if str(m.get("id", "")) == hid and str(m.get("good", "")) == "fish":
				for f in int(m.get("n", 1)):
					own.append("%s/%d" % [hid, f])
		plan.landings.append({"house": hid, "at": land, "n": int(tr.n), "own": own, "salted": set_aside if first else 0, "to": to, "park": str(park.get("kind", "anchor")),
			"row": float(park.get("row", 0.0)), "eff": float(park.get("eff", INF)), "hour": LiveFish.landing_hour(hid)})   # T2: boats land 9:00 to 10:30
		first = false
	if not fish_stalls.is_empty():                            # person 2 of each family not fishing shops at its nearest fish stall in reach
		var reach := float(Households.cfg.needs.food.reach)
		for h in plots.houses:
			if str(h.get("kind", "")) == "annex" or int(h.get("town", 0)) != tid or str(h.get("use", "home")) == "fishing":
				continue
			var hid := house_id(h)
			var best := ""
			var be := INF
			for k in fish_stalls:
				if (at_key[k] as Vector2).distance_to(h.m) > reach * 1.5:
					continue
				var e: float = eff.call(h.m, at_key[k])
				if e < be:
					be = e
					best = k
			var fs: Dictionary = w.get("fish_sum", {})
			for f in int(h.get("families", 1)):                   # L6: a family the daily sum reaches with fish shops too, by the nearest stall,
				var fk := "%s/%d" % [hid, f]                          # even where the lanes alone are longer than the reach (the piazza is open ground)
				if best != "" and (be <= reach or fs.has(fk)):
					plan.shoppers.append({"fam": fk, "stall": best, "eff": minf(be, reach), "first": fs.has(fk)})
		var firsts: Array = plan.shoppers.filter(func(x): return bool(x.first))   # L6: those the daily sum would feed fish set out first
		var rest: Array = plan.shoppers.filter(func(x): return not bool(x.first))
		plan.shoppers = firsts + rest
	if NewTime.on:                                            # T5: every food carried live, as crates, by the same rules
		_live_plan_foods(tid, w, plan, idx, key_of, at_key, at_of, eff)
	var C: Dictionary = carry_for(tid, svs).get("carry", {})
	plan.carriers = {"mule": int(C.get("mules", 0)), "cart": int(C.get("carts", 0)), "porter": 0 if int(C.get("mules", 0)) + int(C.get("carts", 0)) > 0 else int(LiveFish.cfg.porters)}
	if RealCarry.on:                                          # RC4: a mule goes only where it is given: a leg is carried by the mules locked to it
		var locks: Dictionary = Towns.book(tid).get("mule_locks", {})
		for L in plan.landings:                               # the boat leg: a mule locked to the fishing house carries instead of the family
			L["mules"] = int(locks.get(Carrying.key_house(str(L.house).get_slice("#", 0)), 0))
		var old_links: Array = plan.links                     # RC4: a store house supplies every fish stall in its reach that its card leaves on,
		plan.links = []                                        # not only those the daily sum sent fish to (it may be the player's choice of drop-off)
		for so in w.get("stores", []):
			if int(so.service) >= idx.size():
				continue
			var fk: String = key_of.call("store", int(so.service))
			for l in so.get("links", []):
				var ks := int(l.stall)
				if not bool(l.get("on", true)) or ks >= stalls.size() or not NewTime.foods().has(str(stalls[ks].good)) or int(stalls[ks].service) >= idx.size():
					continue
				var tk: String = key_of.call("stall", int(stalls[ks].service))
				if not at_key.has(fk) or not at_key.has(tk):
					continue
				var e0 := INF
				for ol in old_links:
					if str(ol.from) == fk and str(ol.to) == tk:
						e0 = float(ol.eff)
				if is_inf(e0):
					e0 = eff.call(at_key[fk], at_key[tk])
				plan.links.append({"from": fk, "to": tk, "eff": e0, "cart": _cart_way(at_key[fk], at_key[tk]), "goods": [str(stalls[ks].good)]})
		for li in plan.links:                                 # the store house leg: mules locked to the store house; otherwise the town's porters
			var sv_i := int(str(li.from).get_slice(":", 1))
			li["mules"] = int(locks.get(Carrying.key_service(services[sv_i].at), 0)) if sv_i >= 0 and sv_i < services.size() else 0
		plan.carriers.porter = int(LiveFish.cfg.porters)
		plan.carriers.mule = 0
	return plan


var _way_cache := {}                         # T5: effort between two spots, found once and shared by every food

## T5: the foods other than fish join the live plan: where each is made (its maker's house) and the hour it is ready,
## its stalls and the store houses that send to them; and each family's choices: the nearest stall of every food in
## reach. The way between two spots is worked out once per town and kept while the lanes stay the same.
func _live_plan_foods(tid: int, w: Dictionary, plan: Dictionary, idx: Array, key_of: Callable, at_key: Dictionary, at_of: Dictionary, eff: Callable) -> void:
	walk_facts()                                              # (F1: forgets the ways found on another map)
	var way := func(a: Vector2, b: Vector2) -> float:
		var k := "%d,%d>%d,%d" % [int(a.x), int(a.y), int(b.x), int(b.y)]
		if not _way_cache.has(k):
			_way_cache[k] = eff.call(a, b)
		return float(_way_cache[k])
	var foods: Array = NewTime.foods()
	var stalls: Array = w.get("stalls", [])
	var by_good := {}
	for st in stalls:
		var g := str(st.good)
		if g == "fish" or not foods.has(g) or int(st.service) >= idx.size():
			continue
		var k: String = key_of.call("stall", int(st.service))
		if not plan.places.has(k):
			plan.places.append(k)
		at_key[k] = services[idx[int(st.service)]].at
		if not by_good.has(g):
			by_good[g] = []
		if not (by_good[g] as Array).has(k):
			by_good[g].append(k)
	for so in w.get("stores", []):
		if int(so.service) >= idx.size():
			continue
		var k: String = key_of.call("store", int(so.service))
		if not plan.places.has(k):
			plan.places.append(k)
		at_key[k] = services[idx[int(so.service)]].at
		for gk in so.get("gave", {}):
			var g := str(gk).get_slice("/", 0)
			var kk := int(str(gk).get_slice("/", 1))
			if g == "fish" or not foods.has(g) or kk >= stalls.size():
				continue
			var sk: String = key_of.call("stall", int(stalls[kk].service))
			var have = null
			for li in plan.links:
				if str(li.from) == k and str(li.to) == sk:
					have = li
			if not at_key.has(sk):
				continue
			if have == null:
				plan.links.append({"from": k, "to": sk, "eff": way.call(at_key[k], at_key[sk]), "cart": true, "goods": [g]})
			elif not (have.get("goods", ["fish"]) as Array).has(g):
				have["goods"] = (have.get("goods", ["fish"]) as Array) + [g]
	for tr in w.get("trips", []):
		var g := str(tr.good)
		if g == "fish" or not foods.has(g) or not at_of.has(str(tr.id)):
			continue
		var to: String = key_of.call("store" if tr.has("store") else "stall", int(tr.get("store", tr.get("stall", -1))))
		if not at_key.has(to):
			continue
		var hid := str(tr.id)
		plan.landings.append({"house": hid + "#" + g, "at": at_of[hid], "n": int(tr.n), "own": [], "salted": 0, "to": to, "good": g,
			"park": "house", "row": 0.0, "eff": way.call(at_of[hid], at_key[to]), "hour": LiveFish.ready_hour(hid, g)})
	# each family's choices: its fish stall (already there) and the nearest stall of every other food in reach
	var reach := float(Households.cfg.needs.food.reach)
	var by_fam := {}
	for S in plan.shoppers:
		by_fam[str(S.fam)] = S
		S["options"] = [{"stall": str(S.stall), "eff": float(S.eff), "good": "fish"}]
	for h in plots.houses:
		if str(h.get("kind", "")) == "annex" or int(h.get("town", 0)) != tid:
			continue
		var hid := house_id(h)
		var opts := []
		for g in by_good:
			var best := ""
			var be := INF
			var near: Array = (by_good[g] as Array).filter(func(k): return (at_key[k] as Vector2).distance_to(h.m) <= reach * 3.0)
			near.sort_custom(func(a, b): return (at_key[a] as Vector2).distance_squared_to(h.m) < (at_key[b] as Vector2).distance_squared_to(h.m))
			for k in near.slice(0, int(NewTime.cfg.get("ways_tried", 2))):   # T5: the ways to the nearest two stalls only
				var e: float = way.call(h.m, at_key[k])
				if e < be:
					be = e
					best = k
			var summed := false                                  # T5: as for fish, a family the daily sum fed this food may walk further
			for f0 in int(h.get("families", 1)):
				summed = summed or (w.get("sum_had", {}).get(g, {}) as Dictionary).has("%s/%d" % [hid, f0])
			if best != "" and (be <= reach or summed):
				opts.append({"stall": best, "eff": minf(be, reach), "good": g})
		if opts.is_empty():
			continue
		for f in int(h.get("families", 1)):
			var fk := "%s/%d" % [hid, f]
			if by_fam.has(fk):
				(by_fam[fk].options as Array).append_array(opts)
			elif str(h.get("use", "home")) != "fishing":
				var o0: Dictionary = opts[0]
				plan.shoppers.append({"fam": fk, "stall": str(o0.stall), "eff": float(o0.eff), "first": true, "options": opts.duplicate()})


var live_parking := {}                      # L3: house id -> where its boat parks today {"kind", "at", "eff", "row", "hours"}

## W1 (v1.225): is this spot land or a breakwall (for calm water: what blocks the view out to sea)? Piers on posts do not.
var _walls_for := ""
var _walls := []
func calm_blocked(q: Vector2, extra := []) -> bool:
	if height(q.x, q.y) > 0.0:
		return true
	var sig := ""
	for s in services:
		if str(s.kind) == "breakwall" and s.has("pts"):
			sig += str(s.pts)
	if sig != _walls_for:
		_walls_for = sig
		_walls = []
		for s in services:
			if str(s.kind) == "breakwall" and s.has("pts"):
				_walls.append_array(Breakwall.shapes(s.pts, 0.5))
	for poly in _walls + extra:
		if Geometry2D.is_point_in_polygon(q, PackedVector2Array(poly)):
			return true
	return false


## W1: how calm the water is at a spot ("open", "half", "calm"), remembered until a wall, dock or pier changes.
var _calm_cache := {}
var _calm_sig := ""
func calm_at(q: Vector2) -> String:
	if not Calm.on():
		return "open"
	var sig := ""
	for s in services:
		if str(s.kind) in ["breakwall", "dock", "pier", "quay"] and not s.has("site"):
			sig += "%s%d;" % [str(s.at), hash(s.get("pts", s.get("n", 0)))]
	if sig != _calm_sig:
		_calm_sig = sig
		_calm_cache = {}
	var k := str(q.snapped(Vector2(2, 2)))
	if not _calm_cache.has(k):
		_calm_cache[k] = Calm.band(Calm.open_share(q, func(p: Vector2) -> bool: return calm_blocked(p)))
	return str(_calm_cache[k])


## W1: a town's harbour water: how calm it is at the head of its first dock (open with no dock).
func town_calm(tid: int) -> String:
	var d = _dock_of(tid)
	if d == null:
		return "open"
	var L := Piers.line_of(d, dock_length() - Piers.head())
	return calm_at((L.at as Vector2) + (L.dir as Vector2) * (float(L.len) + float(harbour_cfg().berths.off)))


## L5 (v1.226): with live fish, the fish marks are the fish there at this moment: where each boat landed, each store
## house and each stall; the day's sum's words stay on the cards.
func _live_marks(F: Dictionary, tid: int) -> void:
	var T: Dictionary = LiveFish.towns[tid]
	var live_stalls := []
	for st in F.stalls:
		var n := 0
		for i in services.size():
			if (services[i].at as Vector2).distance_to(st.at) < 0.5:
				n = LiveFish.held(T, "stall:%d" % i)
		live_stalls.append({"at": st.at, "stock": n, "sold": 0})
	F.stalls = live_stalls
	var live_stores := []
	for i in services.size():
		var k := "store:%d" % i
		if T.places.has(k) or (T.plan.get("places", []) as Array).has(k):
			live_stores.append({"at": services[i].at, "n": LiveFish.held(T, k)})
	F.stores = live_stores
	for L in T.plan.get("landings", []):
		var n := LiveFish.held(T, "land:" + str(L.house))
		if n > 0:
			F.stores.append({"at": L.at, "n": n})
		if (T.stuck as Dictionary).has("land:" + str(L.house)):
			F.idle.append({"at": L.at, "reason": "no_way", "n": n, "soft": false})
	var keep := []
	for h in F.hauls:                                         # the arrows stay; the day's trips are drawn from the live plan
		keep.append(h)
	F.hauls = keep


## L3 (v1.224): the spots a fishing house's boat may park at, and the quickest of them to the drop-off: anchored off
## the house (the catch is rowed ashore), a boat ramp in landing reach (one boat a ramp), or a berth on a dock or pier
## of the town that no route or outpost boat holds and is deep enough for a gozzo (the catch is carried along the deck).
func _live_park(hid: String, home: Vector2, drop, tid: int, eff: Callable, taken: Dictionary) -> Dictionary:
	var H := harbour_cfg()
	if HarbourMaster.on() and land == "island":                # M1: where the harbour master put it; the catch comes ashore there
		var sp := moorings().spot("fish:%s:0" % hid)
		if not sp.is_empty():
			var o := {"kind": {"deck": "berth", "buoy": "buoy"}.get(sp.how, sp.how), "at": sp.land, "row": 0.0, "eff": INF}
			if drop != null:
				if sp.how == "deck":
					var foot: Vector2 = sp.foot
					for h in moorings().hosts():
						if str(h.id) == str(sp.id.host):
							foot = h.line.at if not h.line.has("quay") else sp.land
					o.eff = float(sp.along) + eff.call(foot, drop)
				elif sp.how == "buoy":
					o.at = home
					o.eff = eff.call(home, drop)
					o.row = float(LiveFish.cfg.parking.row_h)
				else:
					o.eff = eff.call(sp.land, drop)
			if Calm.on():
				o["calm"] = calm_at(sp.at)
				o["row"] = float(o.row) + Calm.unload_h(str(o.calm))
			var one := LiveFish.pick_parking([o])
			live_parking[hid] = one if not one.is_empty() else o
			return live_parking[hid]
	var opts := []
	if drop == null:
		return {"kind": "anchor", "at": home, "eff": INF, "row": float(LiveFish.cfg.parking.row_h)}
	opts.append({"kind": "anchor", "at": home, "eff": eff.call(home, drop), "row": float(LiveFish.cfg.parking.row_h)})
	for s in services:
		if s.has("site") or int(s.get("town", 0)) != tid or (s.at as Vector2).distance_to(home) > float(H.landing_within):
			continue
		if str(s.kind) == "slipway" and not taken.has("ramp:" + str(s.at)):
			opts.append({"kind": "ramp", "at": s.at, "eff": eff.call(s.at, drop), "row": 0.0, "claim": "ramp:" + str(s.at)})
		elif str(s.kind) in ["dock", "pier"]:
			var L := Piers.line_of(s, dock_length() - Piers.head())
			var k := 0
			for sp in Piers.berth_spots(L, H.berths):
				var claim := "berth:" + str((sp as Vector2).round())
				k += 1
				if taken.has(claim) or -height((sp as Vector2).x, (sp as Vector2).y) < Routes.depth_need("gozzo"):
					continue
				if int(taken.get("route_left", taken.get("used", 0))) > 0:
					taken["route_left"] = int(taken.get("route_left", taken.get("used", 0))) - 1   # this one is a route boat's
					taken[claim] = true
					continue
				var along := maxf(0.0, ((sp as Vector2) - (L.at as Vector2)).dot(L.dir as Vector2))
				opts.append({"kind": "berth", "at": sp, "eff": along + eff.call(L.at, drop), "row": 0.0, "claim": claim})
	if Calm.on():                                             # W1: boats unload faster in calm water
		for o in opts:
			var cb := calm_at(o.at if str(o.kind) != "anchor" else home)
			o["calm"] = cb
			o["row"] = float(o.get("row", 0.0)) + Calm.unload_h(cb)
	var best := LiveFish.pick_parking(opts)
	if best.has("claim"):
		taken[str(best.claim)] = true
	live_parking[hid] = best
	return best


## v1.281: the families of a town that pick their good where it grows today: [{"home", "spot", "good", "n", "id"}],
## from what the day's sum made (Gather has the rules).
func gatherers(tid: int) -> Array:
	var out := []
	if not Gather.on() or land != "island":
		return out
	var work: Dictionary = trade_by.get(tid, {})
	var res := Island.resources()
	for m in work.get("makers", []):
		var g := str(m.get("good", ""))
		if not Gather.has(g) or not m.has("at"):
			continue
		var sp = Gather.spot(m.at, g, res)
		if sp == null:
			continue
		var total := int(m.get("made", 0))
		for tr in work.get("trips", []):
			if str(tr.id) == str(m.id) and str(tr.good) == g:
				total = maxi(total, int(tr.n))
		if total > 0:
			out.append({"home": m.at, "spot": sp, "good": g, "n": total, "id": str(m.id)})
	return out


## RC5: the acted-out runs of the goods on the daily sum (store house to stall, dock and trading post) that hold something
## now, on their way out: [{"id", "at", "n", "good", "kind", "at3", "from", "to", "room"}]. "" = every good.
func runs_now(good := "") -> Array:
	var out := []
	if movers == null or not MoversView.on or not RealCarry.on:
		return out
	var now := Coin.clock
	var k := 0
	for t in movers.trips:
		k += 1
		if now < float(t.start) or now > float(t.end) or int(t.get("n", 0)) <= 0 or not (str(t.get("why", "")) in ["store", "boat"]) or (good != "" and str(t.good) != good):
			continue
		var w := Movers.where(t, now)
		if bool(w.seen) and not bool(w.back) and not bool(w.still):
			var p: PackedVector2Array = t.path
			out.append({"id": "run:%d:%s" % [k, str(t.good)], "at": w.at, "n": int(t.n), "land": true, "good": str(t.good), "kind": str(t.kind),
				"at3": Vector3(w.at.x, float(w.y), w.at.y), "from": p[0], "to": p[p.size() - 1], "room": int(Movers.cfg.per_trip.get(str(t.kind), 3))})
	return out


## v1.281: the goods each picker has now, where the picker is: [{"id", "at", "n"}] (drawn by live_view like the boats' catch).
func gather_now(good: String) -> Array:
	var out := []
	if movers == null or not MoversView.on or not Gather.has(good):
		return out
	var now := Coin.clock
	for t in movers.trips:
		if str(t.get("why", "")) != "gather" or str(t.good) != good or now < float(t.start) or now > float(t.end):
			continue
		var n := Gather.count(t, now, int(t.n), float(t.get("beat", 0.0)))
		if n <= 0:
			continue
		var w := Movers.where(t, now)
		if bool(w.seen):
			out.append({"id": "pick:%s:%s" % [str(t.id), good], "at": w.at, "n": n, "land": true})
	return out


## v1.280: the catch aboard each fishing boat now, where the boat is: [{"id", "at", "n"}]. A house with several boats
## has its catch shared between them. LiveFish.aboard has the rule; live_view draws the badges.
func boats_catch(good: String) -> Array:
	var by := {}
	for boat in boats_node.get_children():
		if boat.has_meta("house") and not boat.is_queued_for_deletion():
			(by.get_or_add(str(boat.get_meta("house")), []) as Array).append(boat)
	var hour := live_hour()
	var out := []
	for tid in LiveFish.towns:
		for L in (LiveFish.towns[tid] as Dictionary).get("plan", {}).get("landings", []):
			if str(L.get("good", "fish")) != good:
				continue
			var bs: Array = by.get(str(L.house), [])
			if bs.is_empty() or not FishingDay.on():
				var n := LiveFish.aboard(L, hour)
				if n <= 0:
					continue
				if bs.is_empty():                                # no boat drawn: the number stands where it will land
					out.append({"id": "boat:%s" % str(L.house), "at": L.at, "n": n})
					continue
				for i in bs.size():
					var share := n / bs.size() + (1 if i < n % bs.size() else 0)
					var gp: Vector3 = (bs[i] as Node3D).global_position
					if share > 0:
						out.append({"id": "boat:%s:%d" % [str(L.house), i], "at": Vector2(gp.x, gp.z), "n": share})
				continue
			var all := int(L.get("n", 0)) + (L.get("own", []) as Array).size() + int(L.get("salted", 0))
			for i in bs.size():                                  # H1: each boat's own part of the catch goes up while that boat fishes
				var n := LiveFish.aboard(L, hour, fishing_day().catch_hours(bs[i]), all / bs.size() + (1 if i < all % bs.size() else 0))
				if n > 0:
					var gp: Vector3 = (bs[i] as Node3D).global_position
					out.append({"id": "boat:%s:%d" % [str(L.house), i], "at": Vector2(gp.x, gp.z), "n": n})
	return out


## L2: the live fish's hour of the day: from dawn (the rent day starts at dawn) on, past midnight as 24 and over.
func live_hour() -> float:
	var h := day_hour()
	return h + 24.0 if h < float(Coin.cfg.day.dawn_hour) - 0.001 else h


var _live_sig := ""
## L2: every rent day each town starts its live fish day; between, the hours move on; when the lanes or buildings
## change, the plan's ways are found again (loads on the road keep theirs).
func live_tick(new_day: bool) -> void:
	if not Play.on or not LiveFish.on():
		return
	var _lf := Time.get_ticks_usec()                          # L6: a named part of the freeze log
	_live_tick(new_day)
	FreezeLog.part("live fish", _lf)


func _live_tick(new_day: bool) -> void:
	var sig := "%d/%d/%d" % [plots.paths.size(), services.size(), str(plots.paths.map(func(p): return p.pts.size())).hash()]
	var wait_sig := false
	for tid in Towns.ids():
		if not LiveFish.towns.has(tid):
			LiveFish.towns[tid] = LiveFish.blank(Records.today)
			new_day = true
		var T: Dictionary = LiveFish.towns[tid]
		if new_day:
			var _lr := Time.get_ticks_usec()
			LiveFish.advance(T, float(Coin.cfg.day.dawn_hour) + 24.0)
			FreezeLog.part("live fish: the rest of the day", _lr)
			if NewTime.on:                                    # T5: food taken by boat routes and the trade post leaves the live stores
				var shp := shipped_today(tid)
				for g in shp:
					if NewTime.foods().has(str(g)) and int(shp[g]) > 0:
						LiveFish.ship_food(T, str(g), int(shp[g]))
			var _lp := Time.get_ticks_usec()
			var lp := live_plan(tid)
			FreezeLog.part("live fish: the day's plan", _lp)
			var _ln := Time.get_ticks_usec()
			LiveFish.new_day(T, Records.today, lp)
			FreezeLog.part("live fish: the new day", _ln)
		elif sig != _live_sig:
			if spread and _frames_up > 5 and not _steps.is_empty():   # v1.278: after the town has been drawn
				wait_sig = true
			else:
				LiveFish.set_plan(T, live_plan(tid))
		var _la := Time.get_ticks_usec()
		LiveFish.advance(T, live_hour())
		FreezeLog.part("live fish: the hours", _la)
	if not wait_sig:
		_live_sig = sig


## U1 (v1.222): the town has paid: the builders start, and the family stays at its old level until they finish.
## Returns whether the family moves up now (only when the works are switched off).
func _works_start(hid: String, level: int, tid: int, cost := {}, coin := 0) -> bool:
	if not Play.on or not BuildingWorks.on():
		return true
	BuildingWorks.start(hid, level, tid, cost, coin)          # U2: the goods paid for are set aside, to be carried there
	Upgrades.ready.erase(hid)
	return false


## U1: time passes for the builders; a house whose work is done moves up at once (one refresh).
func works_tick(days: float) -> void:
	if not Play.on or not BuildingWorks.on() or BuildingWorks.list.is_empty():
		return
	_works_carry(days)                                         # U2: the materials are carried there first
	if not BuildingWorks.tick(days).is_empty():
		FreezeLog.cause("a house made bigger")
		refresh(false)


## U2 (v1.227): carts, mules and porters of each town carry the set-aside goods from its store house (or the heap at
## its well) to the houses being made bigger, in real loads; a house removed meanwhile gets its goods back to the stock.
var _works_eff := {}
var _works_eff_sig := ""
var _works_men := {}
var _works_men_n := -1
var _works_men_at := 0
func _works_carry(days: float) -> void:
	var at_of := {}
	for h in plots.houses:
		if str(h.get("kind", "")) != "annex":
			at_of[house_id(h)] = h.m
	for id in BuildingWorks.list.keys():                      # a house that has gone: its goods go back, its loads turn back
		if not at_of.has(str(id)):
			works_call_off(str(id))
	var sig := "%d/%d/%d" % [plots.paths.size(), services.size(), str(plots.paths.map(func(p): return p.pts.size())).hash()]
	if sig != _works_eff_sig:
		_works_eff_sig = sig
		_works_eff = {}
	# v1.273: who can carry is counted twice a second of real time, or when the services change, not on every frame
	var now_ms := Time.get_ticks_msec()
	if _works_men.is_empty() or _works_men_n != services.size() or now_ms - _works_men_at > 500:
		_works_men_n = services.size()
		_works_men_at = now_ms
		_works_men = {}
	var carriers := _works_men
	for tid in (Towns.ids() if _works_men.is_empty() else []):
		var svs := services.filter(func(s): return int(s.get("town", 0)) == int(tid))
		var C: Dictionary = carry_for(int(tid), svs).get("carry", {})
		carriers[int(tid)] = {"cart": int(C.get("carts", 0)), "mule": int(C.get("mules", 0)), "porter": int(BuildingWorks.cfg.get("porters", 2))}
	var eff := func(id: String) -> float:
		if not _works_eff.has(id):
			var tid := int(BuildingWorks.list[id].get("town", 0))
			var from := works_spot(tid)
			var p := track_way(from, at_of[id])
			var ys := PackedFloat32Array()
			for q in p:
				ys.append(maxf(0.0, height(q.x, q.y)))
			_works_eff[id] = Track.effort_of(p, ys) if p.size() >= 2 and (p[p.size() - 1] as Vector2).distance_to(at_of[id]) < 3.0 and lane_reaches(from, at_of[id]) else INF
		return float(_works_eff[id])
	var cart_ok := func(_id: String) -> bool: return true
	LiveFish.ready()
	BuildingWorks.carry(BuildingWorks.clock + days * 24.0, carriers, eff, cart_ok, LiveFish.cfg.speed)


## U2: where a town's building goods lie: its first store house, else the heap at its well.
func works_spot(tid: int) -> Vector2:
	for s in services:
		if int(s.get("town", 0)) == tid and Trades.cfg.get("stores", {}).has(str(s.kind)) and not s.has("site"):
			return s.at
	return Towns.book(tid).at


## U2: does a lane join these two spots (the carriers keep to the lanes)?
func lane_reaches(a: Vector2, b: Vector2) -> bool:
	return Movers.route(walk_map(), a, b).size() >= 2


## U2: the upgrade is called off (the card's button, or the house is gone): the goods set aside and the coin go back.
func works_call_off(id: String) -> bool:
	if not BuildingWorks.has(id):
		return false
	var w: Dictionary = BuildingWorks.list[id]
	var b := Towns.book(int(w.get("town", 0)))
	var coin := int(w.get("coin", 0))
	for g in BuildingWorks.call_off(id):
		var n := int((w.get("need", {}) as Dictionary).get(g, 0))
		b.stock[g] = int(b.stock.get(g, 0)) + n
		if str(g) == "stone" and n > 0:
			Origins.gain(b, str(b.get("stone_origin", "plain")), n)
		Records.note(int(b.id), str(g), "back", n)
	b.purse = int(b.purse) + coin
	return true


## U1: after the families were looked at: the finished works go, so their scaffolding comes down.
func _works_after() -> void:
	for id in _works_done:
		BuildingWorks.finish(str(id))
	_works_done = {}


## U1: scaffolding round each house being made bigger, on its walls open to the air (not a wall it shares).
func _draw_works() -> void:
	var sig := str(BuildingWorks.version) + "/" + str(BuildingWorks.list.keys()) + "/" + str(show_houses)
	if sig == _works_sig:
		return
	_works_sig = sig
	var t0 := Time.get_ticks_usec()
	if works_node != null:
		works_node.queue_free()
		works_node = null
	if BuildingWorks.list.is_empty() or not show_houses:
		return
	works_node = Node3D.new()
	works_node.name = "BuildingWorks"
	add_child(works_node)
	var W: Dictionary = BuildingWorks.cfg
	var bay := float(W.bay_m)
	for h in plots.houses:
		if str(h.get("kind", "")) == "annex" or not BuildingWorks.has(house_id(h)):
			continue
		var poly: Array = h.poly
		var faces: Array = h.get("faces", [])
		var y0 := float(h.get("floor_y", height((h.m as Vector2).x, (h.m as Vector2).y)))
		var top := float(h.floors) * float(W.storey_m)
		var c: Vector2 = h.c
		for e in poly.size():
			if e < faces.size() and str(faces[e]) == "party":
				continue                                          # a wall shared with the neighbour: no scaffolding there
			var a: Vector2 = poly[e]
			var b: Vector2 = poly[(e + 1) % poly.size()]
			var len := a.distance_to(b)
			if len < bay * 0.8:
				continue
			var d := (b - a).normalized()
			var out := Vector2(-d.y, d.x)
			if out.dot((a + b) * 0.5 - c) < 0.0:
				out = -out
			var bays := maxi(1, int(floor(len / bay)))
			var start := a + d * (len - bays * bay) * 0.5 + out * float(W.off_m)
			var lift := 0.0
			while lift < top - 0.5:
				for k in bays:
					PropKit.add(works_node, "site_scaffold", Vector3(start.x + d.x * bay * k, y0 + lift, start.y + d.y * bay * k), rad_to_deg(atan2(-d.y, d.x)), "Bay")
				PropKit.add(works_node, "site_scaffold", Vector3(start.x + d.x * bay * (bays - 1), y0 + lift, start.y + d.y * bay * (bays - 1)), rad_to_deg(atan2(-d.y, d.x)), "End")
				lift += float(W.lift_m)
	works_ms = int((Time.get_ticks_usec() - t0) / 1000)


## A family is ready to move up a level (G7): its town pays the level's materials from its
## stock, or the family waits. `upgrade_short` keeps what each town is waiting for, for the panels.
func _pay_upgrade(fam: Dictionary, level: int) -> bool:
	var tid := int(house_town.get(fam.house, 0))
	var hid := str(fam.house)
	if not SaveGame.pending.is_empty():                        # v1.275: a save being loaded: the houses' levels are not back yet
		return false
	if Play.on and BuildingWorks.on() and BuildingWorks.has(hid):   # U1: being made bigger
		if BuildingWorks.done(hid):
			_works_done[hid] = true                              # the work is finished and paid for: the family moves up now
			return true
		Upgrades.ready.erase(hid)                                # not ready again while the builders are at work
		return false
	if not Upgrades.may(str(fam.house), level):              # M6: nothing moves up until the player approves the house
		if fam.has("house_families"):                          # overnight 1: the whole house is ready
			Upgrades.ready[str(fam.house)].n = int(fam.house_families)
		return false
	var cost := Towns.trim(upgrade_cost_in(tid, level), tid)   # G8: the town's perks; M4: lime for the plaster; S5: tiles or slate
	var fn := str(house_fn.get(str(fam.house), "home"))
	var unmet := PackedStringArray()                           # F3: a fishing house's boats
	for n in fleet_needs(tid, fn, level):
		if not bool(n.met):
			unmet.append(str(n.words).left(1).to_lower() + str(n.words).substr(1))
	if not unmet.is_empty():
		upgrade_short[tid] = str(Trades.cfg.trades[fn].fleet.words.short) % [level, "; ".join(unmet)]
		return false
	var fc := fleet_cost(fn, level)
	if int(fc.get("wood", 0)) > 0:
		cost = cost.duplicate()
		cost["wood"] = int(cost.get("wood", 0)) + int(fc.wood)
	if (cost.is_empty() and fc.is_empty()) or not Towns.on:
		fleet_upgraded(tid, fn, level)
		return _works_start(hid, level, tid, {}, 0)
	var b := Towns.book(tid)
	var coin := int((Households.cfg.get("ladder", {}).get("coin", {}) as Dictionary).get(str(level), 0)) if Households.ladder() else 0   # overnight 1: the builders' wages, once per house
	coin += int(fc.get("coin", 0))
	if coin > int(b.purse):
		upgrade_short[tid] = "A house is ready for level %d, but its builders want %d coin and %s has %d." % [level, coin, str(b.name), int(b.purse)]
		return false
	var up_parts := Origins.spend(b, int(cost.get("stone", 0))) if Play.can_pay_goods(cost, b.stock) else {}   # M1
	if Play.pay_goods(cost, b.stock):
		if coin > 0:
			b.purse = int(b.purse) - coin
			Records.note(tid, "coin", "homes", coin)
		for g in cost:
			Records.note(tid, g, "homes", int(cost[g]))
		upgrades_today[tid] = int(upgrades_today.get(tid, 0)) + 1
		upgrade_short.erase(tid)
		fleet_upgraded(tid, fn, level)
		return _works_start(hid, level, tid, cost, coin)
	upgrade_short[tid] = ("A house is ready for level %d, but %s." if Households.ladder() else "A family is ready for level %d, but %s.") % [level, Play.home_short(cost, b.stock).replace("a home needs", "the bigger home needs")]
	return false


## What a town's approval is worked out from (G6; Approval.score has the rule).
func approval_facts(tid: int) -> Dictionary:
	Approval.ready()
	var sum: Dictionary = town_sum.get(tid, {})
	var n := int(sum.get("families", 0))
	var w: Dictionary = trade_by.get(tid, {})
	var foods := 0
	for g in w.get("had", {}):
		if str(Trades.cfg.goods[g].get("need", "")) == "food" and n > 0 and (w.had[g] as Dictionary).size() >= float(Approval.cfg.variety_share) * n:
			foods += 1
	var step := 0
	for s in services:
		if int(s.get("town", 0)) != tid or s.has("site"):
			continue
		step = maxi(step, 3 if str(s.kind) in ["church", "church_rustic"] else (2 if str(s.kind) == "chapel" else (1 if str(s.kind) == "shrine" else 0)))
	var b := Towns.book(tid)
	return {"families": n, "wealth": float(sum.get("wealth", 0.0)), "foods": foods, "faith_step": step,
		"osteria": int(w.get("goods", {}).get("wine", {}).get("sold", 0)) > 0, "waiting": int(Play.waiting_by.get(tid, 0)),
		"broke": int(b.purse) == 0 and int(b.last_upkeep) > int(b.last_rent) and int(b.rent_days) > 0}


## The shown town's approval, 0 to 100.
func shown_approval() -> Dictionary:
	return approval_by.get(Towns.active if Towns.on else 0, {"score": 50, "parts": []})


## A family leaves a town whose approval has stayed very low (G6): one with no job first, the
## furthest from the well. Returns true if one went.
func family_leaves(tid: int) -> bool:
	var from := jobless_homes(tid)
	if from.is_empty():
		for h in plots.houses:
			if h.kind != "annex" and int(h.get("town", 0)) == tid and int(Play.homes.get(Play.plot_id(h), 0)) > 0:
				from.append(Play.plot_id(h))
	if from.is_empty():
		return false
	var id: String = from[0]
	Play.homes[id] = int(Play.homes[id]) - 1
	if int(Play.homes[id]) <= 0:
		Play.homes.erase(id)
		Play.home_town.erase(id)
	return true


## What the game says about arrivals, for the panel.
func arrivals_line() -> String:
	var n := Play.families(Towns.active if Towns.books.size() > 1 else -1)
	var wealth := float(shown().get("wealth", 0.0))
	var wait := Approval.arrival_seconds(n, float(shown_approval().score), Growth.speed) * Towns.effect("arrival_wait_factor")
	var t := ""
	if shown_waiting() > 0:
		t = "%d famil%s waiting for a plot: approve more." % [shown_waiting(), "y is" if shown_waiting() == 1 else "ies are"]
	elif plots.paths.is_empty():
		t = "Nobody comes yet: draw a lane first."
	elif shown_room() <= 0:
		t = "Nobody comes: no approved plot is free.\nApprove more plots with the brush."
	elif home_short.has(Towns.active if Towns.on else 0):
		t = "Nobody can be housed: %s. Quarry families cut stone and woodcutters cut wood each rent day." % str(home_short[Towns.active if Towns.on else 0])
	elif wait <= 0.0:
		t = "Nobody comes: arrivals are paused." if Growth.speed == "paused" else "Nobody comes: approval is %d%%, under the %d%% families look for." % [int(shown_approval().score), int(Approval.cfg.stop_below)]
	else:
		t = "Next family in about %d s (%d place%s free)" % [int(ceil(maxf(0.0, wait - float(Towns.book().grow_t)))), shown_room(), "" if shown_room() == 1 else "s"]
		if n >= int(Play.cfg.arrivals.first_families):
			t += "\nThey come %s: approval %d%%." % [pace_word(Approval.rate(n, float(shown_approval().score))), int(shown_approval().score)]
	return t


static func pace_word(rate: float) -> String:
	return "quickly" if rate >= 1.5 else ("steadily" if rate >= 0.75 else "slowly")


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
	return "%d|%s|%s|%s|%d|%d|%d|%d|%d|%s|%d" % [plots.paths.size(), last, ",".join(PackedStringArray(fk)), ",".join(sv), Suggest.version, PlotEdit.next, PlotEdit.hand.size(), PlotEdit.bare.size(), PlotDraw.version, str(Cottages.to_save()).md5_text(), Play.approved.size()]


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
	var r := Uses.brush(plots.houses, _hover, float(Play.cfg.approve.radius), brush_use)
	_brush_set += int(r.set)
	if int(r.skipped) > 0:
		_brush_why = str(r.why)
		for h in plots.houses:                                 # count each skipped house once a stroke
			if h.kind != "annex" and ((h.m as Vector2).distance_to(_hover) <= float(Play.cfg.approve.radius) or Plots._inside(h.poly, _hover)) and Uses.can(h, brush_use) != "":
				_brush_skip[house_id(h)] = true
	if _brush_set > 0 or not _brush_skip.is_empty():
		note = stroke_text()
		_status()


func stroke_text() -> String:
	var t := "%d house%s changed to: %s" % [_brush_set, "" if _brush_set == 1 else "s", str(Uses.cfg.uses[brush_use].label).to_lower()]
	if not _brush_skip.is_empty():
		t += "; %d skipped (%s)" % [_brush_skip.size(), _brush_why]
	return t + "."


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


## Switch the game rules on or off (v1.58). On: houses only on approved plots as families
## arrive, wealth from needs, no automatic shops. Off: the test field as it was.
func set_play(on: bool) -> void:
	Play.on = on
	Households.on = on
	Uses.auto = not on
	if not on and tool == "approve":
		set_tool("draw")
	if play_btn:
		play_btn.text = " Game rules: on " if Play.on else " Game rules: off "
		hh_btn.text = " Households: on " if Households.on else " Households: off "
		approve_btn.visible = Play.on
		brush_btn.visible = Play.on
		more_box.visible = not Play.on
		more_btn.text = " Test tools - " if more_box.visible else " Test tools + "
		_play_buttons()
	refresh(false)
	if game_ui:
		game_ui.set_test(game_ui.test_open)
		game_ui.update()


## Buttons that only make sense in the test field are hidden while the game rules are on.
func _play_buttons() -> void:
	for b in [view_btn, hh_btn, forget_btn, clear_btn]:
		b.visible = not Play.on
	head_lbl.text = "Borgo: build a village" if Play.on else "Paths and plots"


## v1.141: save to a slot ("auto", "1" to "3"); the note says how it went.
func save_game(slot: String) -> void:
	FreezeLog.cause("a save")
	SaveGame.save(self, slot)
	note = SaveGame.last_note
	print(SaveGame.last_note)
	if game_ui:
		game_ui.toast(SaveGame.last_note)
		game_ui.update()


## v1.141: load a slot: the saved state goes back and the scene is rebuilt from it.
func load_game(slot: String) -> void:
	FreezeLog.cause("a load")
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
	NewGame.start(self)


## Things in the yards (v1.32). yard_life.gd decides what stands where; here it is given a
## height and drawn. Walls that look onto a lane or a neighbour get nothing.
func _draw_life() -> void:
	for c in life_props.get_children():
		c.queue_free()
	var mb := MeshBuilder.new()
	life_count = 0
	if show_houses and YardLife.on:
		var stretches := []
		for h in plots.houses:
			if h.has("cottage"):                                  # v1.217: its yard has its own things
				continue
			for i in (h.faces as Array).size():
				if h.faces[i] == "lane" or h.faces[i] == "party":
					continue
				var w := _wall(h, i)
				if float(w.len) < 2.0:
					continue
				stretches.append({"p": w.p, "dir": w.dir, "out": w.out, "len": w.len, "use": h.get("use", "home"), "seed": int(h.seed) * 7 + i})
		var level_ok := Callable()
		if hill:
			level_ok = func(p: Vector2) -> bool: return cut_at(p) or not is_nan(court_at(p))
		var things := YardLife.plan(plots, stretches, level_ok)
		life_count = things.size()
		var rng := RandomNumberGenerator.new()
		var y_at := func(p: Vector2) -> float:
			if not hill:
				return 0.03
			if cut_at(p):                                     # a back yard: its floor is the nearest house's floor
				var best := 1e9
				var fy := 0.0
				for yd in yards:
					var m: Vector2 = ((yd.poly[0] as Vector2) + yd.poly[2]) * 0.5
					if m.distance_to(p) < best:
						best = m.distance_to(p)
						fy = yd.y
				return fy + 0.02
			return _ground_y(p) + 0.03
		for t in things:
			rng.seed = int(t.seed)
			var at: Vector2 = t.at
			var dir: Vector2 = t.dir
			var out: Vector2 = t.out
			var y: float = y_at.call(at + out * 0.5)
			var dir3 := Vector3(dir.x, 0, dir.y)
			var out3 := Vector3(out.x, 0, out.y)
			if t.kind == "pots":
				var half: float = float(t.along) * 0.5 - 0.2
				Props.pot_row(mb, rng, _v3(at - dir * half + out * 0.3, y), _v3(at + dir * half + out * 0.3, y), rng.randi_range(3, 6), out3)
			elif t.kind == "jar":
				Props.jar(mb, _v3(at + out * 0.5, y), rng.randf_range(0.8, 1.05))
				if rng.randf() < 0.5:
					Props.pot(mb, rng, _v3(at + out * 0.4 + dir * 0.6, y), rng.randf_range(0.7, 1.2))
			elif t.kind == "washing":
				var hgt: float = YardLife.cfg.washing.height
				var to: Vector2 = t.to
				Props.washing_line(mb, rng, _v3(at + out * 0.05, y + hgt), _v3(to, y + hgt))
				if t.pole:
					mb.box("wood", _v3(to, y + hgt * 0.5 + 0.1), Vector3(0.09, hgt + 0.2, 0.09), Basis.IDENTITY, Color(0.36, 0.29, 0.22))
			else:
				var size := PropKit.size(t.prop, t.variant)
				var deep := size.x if absf(float(t.turn)) > 45.0 else size.z
				var c := at if t.kind == "well" else at + out * (0.15 + deep * 0.5)
				if YardLife.cfg.things.get(t.kind, {}).get("pivot", "") == "wall":      # plant groups (v1.46): made to stand against a wall, facing out
					HousePlants._put(life_props, "yard", t.prop, t.variant, _v3(at + out * 0.04, y), HousePlants.colours(int(t.seed)), rad_to_deg(atan2(out.x, out.y)))
				elif String(t.prop).begins_with("pot_") or String(t.prop).begins_with("urn_") or String(t.prop).begins_with("bowl_"):
					HousePlants._put(life_props, "yard", t.prop, t.variant, _v3(c, y), HousePlants.colours(int(t.seed)), rng.randf() * 360.0)
				else:
					PropKit.add(life_props, t.prop, _v3(c, y), rad_to_deg(atan2(-dir.y, dir.x)) + float(t.turn), t.variant)
			_dbg.append("%s %.0f,%.1f,%.0f,%.0f" % [t.kind, at.x, y + 1.0, at.y, rad_to_deg(atan2(out.x, out.y))])
	life_mi.mesh = mb.commit(mats)


## Doorsteps (v1.24). Every door gets a stone threshold. Where the lane is lower than the floor
## at the door, a landing at floor level and a flight of steps along the wall, climbing down in
## whichever direction the lane comes up to meet it soonest. Numbers: plots.json -> hill.steps.
func _draw_steps() -> void:
	var mb := MeshBuilder.new()
	for c in step_kit.get_children():
		c.queue_free()
	if hill and show_houses:
		var T: Dictionary = plots.cfg.hill.steps
		var col := Color(0.80, 0.77, 0.71)
		var use_kit: bool = kit_bases and Kit.has("steps")
		var SP: Dictionary = Kit.pieces.get("steps", {})
		var many := {}
		var gh: float = Kit.dim("ground_h")
		var uh: float = Kit.dim("upper_h")
		var put := func(node: String, at2: Vector2, top: float, out3: Vector3) -> void:
			var key := "steps/" + node
			if not many.has(key):
				many[key] = []
			many[key].append(Transform3D(Basis(Vector3.UP.cross(out3), Vector3.UP, out3), _v3(at2, top)))
		for h in plots.houses:
			if not house_nodes.has(h.key) or not (house_nodes[h.key] as Node).has_meta("info"):
				continue
			var info: Dictionary = house_nodes[h.key].get_meta("info")
			var fy0: float = h.floor_y
			for i in mini((info.walls as Array).size(), (h.local as Array).size()):
				var w := _wall(h, i)
				for bay in info.walls[i].bays:
					var upf: int = bay.get("door_floor", 0)
					if not (bay.ground in ["door", "archdoor"]) and upf == 0:
						continue
					var fy := fy0 + (gh + uh * (upf - 1) if upf > 0 else 0.0)   # the floor this door is on
					var out: Vector2 = w.out
					var dir: Vector2 = w.dir
					var at: Vector2 = (w.p as Vector2) + dir * float(bay.u)
					var out3 := Vector3(out.x, 0, out.y)
					var dir3 := Vector3(dir.x, 0, dir.y)
					var basis := Basis(dir3, Vector3.UP, out3)
					var deep: float = T.depth
					var ly := _pave_y(at + out * (deep + 0.3))
					var drop := fy - ly
					if drop < float(T.from):
						if drop > -0.12:
							if upf == 0:                         # level with the lane: pots by the door (v1.45)
								HousePlants.doorstep(info.walls[i].node, bay, HousePlants.band(h.wealth, house_bare(h)), int(h.seed), pot_slots(h.m))
							if use_kit:
								put.call(SP.threshold, at, fy, out3)
							else:
								mb.box("stone", _v3(at + out * 0.3, fy - 0.03), Vector3(1.3, 0.1, 0.5), basis, col)
						continue
					# the landing, solid down into the lane
					var lw: float = T.landing
					if use_kit:
						put.call(SP.landing, at, fy, out3)
					else:
						mb.box("stone", _v3(at + out * (deep * 0.5 + 0.05), (fy + ly) * 0.5 - 0.16), Vector3(lw, drop + 0.3, deep), basis, col)
					# which way to go down: try both ways along the wall, take the shorter flight
					var best := []
					for sgn: float in [1.0, -1.0]:
						var flight := []
						var top := fy
						var ok := false
						for sidx in int(T.max_steps):
							top -= drop / ceilf(drop / float(T.riser)) if sidx == 0 else float(T.riser)
							var u := lw * 0.5 + float(T.tread) * (sidx + 0.5)
							var sp := at + dir * (sgn * u)
							var g := _pave_y(sp + out * (deep + 0.3))
							if top <= g + 0.03:
								ok = true
								break
							flight.append([sp, top, g])
						if ok and (best.is_empty() or flight.size() < (best[0] as Array).size()):
							best = [flight]
					if best.is_empty():
						continue
					var shade := 0
					_dbg.append("steps%d %.0f,%.1f,%.0f,%.0f drop %.2f" % [(best[0] as Array).size(), at.x, fy, at.y, rad_to_deg(atan2(out.x, out.y)), drop])
					var flight: Array = best[0]
					if flight.size() >= 3 and upf == 0:               # pots up the steps, on the wall side (v1.46)
						var srng := RandomNumberGenerator.new()
						srng.seed = hash([int(h.seed), i, int(bay.i), "steppots"])
						if srng.randf() < float(HousePlants.cfg.step_pots[h.wealth]):
							var last: Array = flight[-1]
							var down: Vector2 = ((last[0] as Vector2) - at).normalized()
							var foot: Vector2 = (last[0] as Vector2) + down * (float(T.tread) * 0.5) + out * 0.2
							var variant: String = "Row3" if flight.size() < 5 else ("Row5" if srng.randf() < 0.5 else "Row5Mixed")
							var scols := HousePlants.colours(int(h.seed))
							scols.merge(pot_slots(h.m), true)
							HousePlants._put(step_kit, "doorstep", "step_pots", variant, _v3(foot, float(last[2])), scols, rad_to_deg(atan2(-down.x, -down.y)))
					for st in best[0]:
						var sp2: Vector2 = st[0]
						var top2: float = st[1]
						var g2: float = st[2]
						shade += 1
						if use_kit:
							put.call(SP.steps[shade % (SP.steps as Array).size()], sp2, top2, out3)
						else:
							mb.box("stone", _v3(sp2 + out * (deep * 0.5 + 0.05), (top2 + g2) * 0.5 - 0.16), Vector3(float(T.tread), top2 - g2 + 0.3, deep), basis, col.darkened(0.04 * (shade % 3)))
		if use_kit:
			_kit_batches(many, _kit_km(), step_kit)
	steps_mi.mesh = mb.commit(mats)


func _draw_lanes() -> void:
	var mb := MeshBuilder.new()
	var hw := plots.half_w
	var pale := Color(0.80, 0.76, 0.69)
	var tread_col := Color(0.76, 0.73, 0.67)
	var LS: Dictionary = Play.cfg.get("lane_surface", {})      # follow-on C: dirt first, paving as the houses along a lane rise
	var surf_on: bool = Play.on and bool(LS.get("on", false)) and not lanes_plain
	var by_lane := {}                                          # lane -> [[front middle, house level], ...]
	if surf_on:
		for h in plots.houses:
			if str(h.get("kind", "")) != "annex" and h.has("path"):
				if not by_lane.has(int(h.path)):
					by_lane[int(h.path)] = []
				by_lane[int(h.path)].append([h.m, int(h.get("level", 1))])
	var lane_mats := {}
	_lane_looks = {}
	var stone: bool = StoneRun.on("stone") and StoneWall.on      # S2: edges and walls in separate stones, floors in worn cobbles
	LaneStone.ready()
	var beside := _beside_lanes() if stone else {}
	if stone:                                                 # W2: no wall or edging stones where a ramp's way comes in
		var J := ramp_joins()
		_lanes_joins = _lanes_open()
		for sv in services:                                     # G5: nor where the slope of a breakwall does
			if not (sv.get("land", []) as Array).is_empty():
				_note_beside(beside, PackedVector2Array(sv.land))
		for k in J:
			if not J[k].is_empty() and str(J[k].kind) == "lane":
				_note_beside(beside, RampJoin.shape(J[k], RampJoin.half_of(J[k])))
	if stone:
		LaneStone.ready()
		if lane_stone.root.get_parent() == null:
			lanes_mi.add_child(lane_stone.root)
		lane_stone.laid = 0
		lane_stone.keep_only(plots.lines.size())
	lane_stone.root.visible = stone
	for pi in plots.lines.size():
		var lk := PackedInt32Array()
		lk.resize((plots.lines[pi].pts as PackedVector2Array).size())
		var ln: Dictionary = plots.lines[pi]
		var pts: PackedVector2Array = ln.pts
		var nrm: PackedVector2Array = ln.nrm
		var ys: PackedFloat32Array = lane_ys[pi]
		var others := ~plots.path_bit(pi)
		var prev_end := -1e9
		var isle := isle_name(pts[0]) if pts.size() > 0 else ""
		var stairs := []                                        # S3: the lane's steps, for LaneStone
		var was_step := false
		var edges := [_lane_edge(), _lane_edge()] if stone else []
		for i in pts.size() - 1:
			var a := pts[i]
			var b := pts[i + 1]
			var na := nrm[i]
			var nb := nrm[i + 1]
			# the height at each end of this half-metre piece: sloping on a ramp, level on a step
			var ya: float = ys[i]
			var yb: float = ys[i + 1]
			var stepped: bool = absf(yb - ya) / maxf(a.distance_to(b), 0.01) > STEP_GRADE and not bool(plots.lines[pi].get("cart", false))   # carts plan D1: a cart road is never built as steps
			if stepped:
				ya = (ya + yb) * 0.5
				yb = ya
			var up := Vector3.UP
			if not stepped and absf(yb - ya) > 0.0005:
				var along := Vector3(b.x - a.x, yb - ya, b.y - a.y)
				up = Vector3(na.x, 0, na.y).cross(along).normalized()
				if up.y < 0.0:
					up = -up
			var look := 0
			if surf_on:
				look = LaneSurface.look_at((a + b) * 0.5, by_lane.get(pi, []), LS)
				lk[i] = look
				if stone:                                         # S2: each island's lanes in its own stone: look + 10 for each island
					lk[i] = look + 10 * (absi(hash(isle)) % 1000)
					if not lane_mats.has(lk[i]):
						lane_mats[lk[i]] = _floor_mat(int(LaneStone.cfg.paving_levels[look - 1]), true, str(LaneStone.cfg.paving), false, {"at": pts[0]})
				elif not lane_mats.has(look):
					lane_mats[look] = _paving_mat(look, false)
			var mc := (a + b) * 0.5
			if stone and not stepped and absf(ya - _pad_at(mc)) < 0.15 and (_on_pad(mc + na * hw) or _on_pad(mc - na * hw)):
				pass                                               # S2: across a levelled piazza its own floor is walked on; the lane is not drawn over it
			elif stepped and stone:                               # S3: rows of separate blocks (LaneStone.lane)
				var sub := maxi(1, ceili(absf(ys[i + 1] - ys[i]) / float(LaneStone.cfg.stairs.rise)))
				for q in sub:
					var f0 := float(q) / sub
					var f1 := float(q + 1) / sub
					stairs.append([a.lerp(b, f0), na.lerp(nb, f0), a.lerp(b, f1), na.lerp(nb, f1), lerpf(ys[i], ys[i + 1], (f0 + f1) * 0.5) + 0.05, (ys[i + 1] - ys[i]) / sub])
			elif stepped:
				mb.quad("stone", _v3(a - na * hw, ya + 0.05), _v3(a + na * hw, ya + 0.05), _v3(b + nb * hw, yb + 0.05), _v3(b - nb * hw, yb + 0.05), up, tread_col.darkened(0.05 * (i % 3)))
			else:
				mb.quad("cobble_warm" if look == 0 else "lane_%d" % lk[i], _v3(a - na * hw, ya + 0.05), _v3(a + na * hw, ya + 0.05), _v3(b + nb * hw, yb + 0.05), _v3(b - nb * hw, yb + 0.05), up)
			# the riser where this piece starts higher or lower than the last one ended
			if stone:
				if prev_end > -1e8 and not (stepped and was_step) and absf(prev_end - ya) > 0.03 and (stepped or was_step):   # S3: the edge of the lane above the first step down
					var tl := (b - a).normalized() * (1.0 if ya > prev_end else -1.0)
					stairs.append([a, na, -tl, maxf(prev_end, ya) + 0.055, absf(prev_end - ya)])
				was_step = stepped
			elif prev_end > -1e8 and absf(prev_end - ya) > 0.01:
				var lo := minf(prev_end, ya) + 0.05
				var hi := maxf(prev_end, ya) + 0.05
				var t := (b - a).normalized() * (1.0 if ya > prev_end else -1.0)
				mb.quad("stone", _v3(a - na * hw, lo), _v3(a + na * hw, lo), _v3(a + na * hw, hi), _v3(a - na * hw, hi), Vector3(-t.x, 0, -t.y), tread_col.darkened(0.22))
			prev_end = yb
			if surf_on and i == pts.size() - 2:
				lk[i + 1] = lk[i]
				_lane_looks[pi] = lk                             # (a packed array is copied into the list, so it goes in when full)
			for side: float in [1.0, -1.0]:
				var o0 := a + na * (side * hw)
				var o1 := b + nb * (side * hw)
				if stone:
					var E: Dictionary = edges[0 if side > 0.0 else 1]
					var c := (o0 + o1) * 0.5
					var n := (na + nb).normalized() * side
					var kd := 0
					if plots.lane_at(c + n * 0.15) & others == 0 and not _on_pad(c):
						var gl := minf(height(c.x + n.x * float(LaneStone.cfg.wall_out), c.y + n.y * float(LaneStone.cfg.wall_out)), height(c.x + n.x * 0.12, c.y + n.y * 0.12))
						if not _paved_beside(beside, c + n * 0.3):
							if hill and minf(ya, yb) + 0.05 - gl > float(LaneStone.cfg.wall_from):
								kd = 2
							elif not stepped and look >= int(LS.get("kerb_from", 3)):
								kd = 1
							elif stepped:
								kd = 3
						if hill:
							E.low = minf(E.low, gl)
					var step_up := absf(ys[i + 1] - ys[i]) * 0.5 if stepped else 0.0
					if E.pts.is_empty():
						E.pts.append(o0)
						E.top.append(ys[i] + 0.05 + step_up)
						E.bot.append(ys[i] - 0.4)
						var t3 := Vector2(b.y - a.y, a.x - b.x)
						E.face = 1.0 if t3.dot(n) > 0.0 else -1.0
					E.pts.append(o1)
					E.top[-1] = maxf(E.top[-1], ys[i] + 0.05 + step_up)
					E.top.append(ys[i + 1] + 0.05 + step_up)
					var under: float = (minf(height(o0.x, o0.y), minf(height(o1.x, o1.y), minf(ya, yb))) if not hill else E.low) - float(LaneStone.cfg.sink)
					E.bot[-1] = minf(E.bot[-1], under)
					E.bot.append(under)
					E.low = INF
					E.kind.append(kd)
					continue
				# on a hillside: a retaining wall from the lane's edge down into the ground
				if hill:
					var g0 := minf(height(o0.x, o0.y), height(o1.x, o1.y)) - 0.5
					if minf(ya, yb) - g0 > 0.52:
						mb.quad("rubble", _v3(o0, g0), _v3(o1, g0), _v3(o1, yb + 0.05), _v3(o0, ya + 0.05), Vector3(na.x * side, 0, na.y * side))
				# a pale stone band down each edge, left out where another lane joins and on steps
				if stepped or plots.lane_at((a + b) * 0.5 + (na + nb) * (0.5 * side * (hw + 0.15))) & others != 0:
					continue
				if look > 0 and look < int(LS.get("kerb_from", 3)):   # follow-on C: an earth or rough lane has no kerb stones
					continue
				var i0 := a + na * (side * (hw - 0.26))
				var i1 := b + nb * (side * (hw - 0.26))
				mb.quad("stone", _v3(o0, ya + 0.064), _v3(o1, yb + 0.064), _v3(i1, yb + 0.064), _v3(i0, ya + 0.064), up, pale)
		if stone and pts.size() > 1:
			for E in edges:
				_lane_runs(E, others)
				E.erase("low")
			lane_stone.lane(pi, edges, StoneWall.tint(Origins.colour(Origins.of_island(isle))), _rows_from(pts[0]), stairs, func(p: Vector2) -> float: return height(p.x, p.y))
	_lane_mats = lane_mats
	var lm := mats.duplicate()
	for k in lane_mats:
		lm["lane_%d" % k] = lane_mats[k]
	lanes_mi.mesh = mb.commit(lm)
	floor_tracks_refresh()                                    # PL4: the piazzas' worn tracks follow the lanes



## S2: one side of a lane, to be filled piece by piece (LaneStone.lane).
static func _lane_edge() -> Dictionary:
	return {"pts": PackedVector2Array(), "top": PackedFloat32Array(), "bot": PackedFloat32Array(), "kind": PackedInt32Array(), "face": 1.0, "low": INF}


## S2: no scraps: a stretch of wall or edging shorter than a metre becomes what is on both sides of it; a wall that ends at a
## piazza runs on into the piazza's own wall, so no gap shows in the corner.
func _lane_runs(E: Dictionary, _others: int) -> void:
	var k: PackedInt32Array = E.kind
	var i := 0
	while i < k.size():
		var j := i
		while j < k.size() and k[j] == k[i]:
			j += 1
		if j - i < 2 and i > 0 and j < k.size() and k[i - 1] == k[j]:
			for q in range(i, j):
				k[q] = k[j]
		i = j
	for q in range(1, k.size()):
		if k[q - 1] == 2 and k[q] == 0 and _on_pad(E.pts[q + 1]) and not _on_pad(E.pts[q]):
			k[q] = 2
			break
	for q in range(k.size() - 2, -1, -1):
		if k[q + 1] == 2 and k[q] == 0 and _on_pad(E.pts[q]) and not _on_pad(E.pts[q + 1]):
			k[q] = 2
			break
	E.kind = k


## S2: is this spot on a levelled piazza?
func _on_pad(p: Vector2) -> bool:
	return is_finite(_pad_at(p))


## S2: the height of the levelled piazza this spot is on, or INF.
func _pad_at(p: Vector2) -> float:
	for s in services:
		if s.has("pad_y") and (s.at as Vector2).distance_squared_to(p) < 1600.0 and Towns.on_piazza(s.at, p):
			return float(s.pad_y)
	return INF


## S2: the height the rows of stones are counted from near here: the nearest levelled piazza's, so that a lane's wall and the
## piazza's wall have their rows at the same heights where they meet.
func _rows_from(p: Vector2) -> float:
	var best := INF
	var y := 0.0
	for s in services:
		if s.has("pad_y") and (s.at as Vector2).distance_squared_to(p) < best:
			best = (s.at as Vector2).distance_squared_to(p)
			y = float(s.pad_y)
	return y + 0.05


## S3: paving before plots that have no house yet, on falling ground: it would hang in the air at the lane's height.
func _hangs(w: Array, built: Dictionary) -> bool:
	var drop := 0.0
	var c: Vector2 = ((w[0] as Vector2) + w[1] + w[2] + w[3]) * 0.25
	var ys := [_pave_y(w[0]), _pave_y(w[1]), _pave_y(w[2]), _pave_y(w[3])]
	for i in 4:                                                # against the paving as it is drawn: flat between its corners
		var j := (i + 1) % 4
		for f: float in [0.0, 0.25, 0.5, 0.75]:
			var p := (w[i] as Vector2).lerp(w[j], f)
			drop = maxf(drop, lerpf(ys[i], ys[j], f) - height(p.x, p.y))
	if drop < float(LaneStone.cfg.get("apron_hang", 0.35)):
		return false
	for i in 4:
		for p: Vector2 in [w[i], ((w[i] as Vector2) + w[(i + 1) % 4]) * 0.5]:
			if _paved_beside(built, p + (p - c).normalized() * 0.5):
				return false
	return true


## S2: the paving and houses that lie beside lanes, by 4 m squares, for _paved_beside.
func _beside_lanes(paving := true) -> Dictionary:
	var out := {}
	for list in [plots.wedges if paving else [], plots.houses.map(func(h): return h.poly)]:
		for w in list:
			var box := Rect2(w[0], Vector2.ZERO)
			for p in w:
				box = box.expand(p)
			for ix in range(floori(box.position.x / 4.0), floori(box.end.x / 4.0) + 1):
				for iz in range(floori(box.position.y / 4.0), floori(box.end.y / 4.0) + 1):
					var k := Vector2i(ix, iz)
					if not out.has(k):
						out[k] = []
					out[k].append(PackedVector2Array(w))
	return out


func _note_beside(out: Dictionary, w: PackedVector2Array) -> void:
	var box := Rect2(w[0], Vector2.ZERO)
	for p in w:
		box = box.expand(p)
	box = box.grow(0.6)
	for ix in range(floori(box.position.x / 4.0), floori(box.end.x / 4.0) + 1):
		for iz in range(floori(box.position.y / 4.0), floori(box.end.y / 4.0) + 1):
			var k := Vector2i(ix, iz)
			if not out.has(k):
				out[k] = []
			out[k].append(w)


func _paved_beside(grid: Dictionary, p: Vector2) -> bool:
	for w: PackedVector2Array in grid.get(Vector2i(floori(p.x / 4.0), floori(p.y / 4.0)), []):
		if Geometry2D.is_point_in_polygon(p, w):
			return true
	return false


var lane_stone := LaneStone.new()            # S2

func _draw_yards() -> void:
	if _replanned:
		var sb := MeshBuilder.new()
		for r in (plots.yard_rows if block_paved() else []):      # R6: no stone slab inside a block of lanes
			if not hill:
				sb.quad("cobble", Vector3(r[0], 0.03, r[2]), Vector3(r[1], 0.03, r[2]), Vector3(r[1], 0.03, r[3]), Vector3(r[0], 0.03, r[3]), Vector3.UP)
				continue
			var x: float = r[0]                                 # on a hillside the paving follows the ground, a metre at a time
			while x < float(r[1]) - 0.001:
				var x2 := minf(x + 1.0, float(r[1]))
				sb.quad("cobble", _g3(Vector2(x, r[2]), 0.03), _g3(Vector2(x2, r[2]), 0.03), _g3(Vector2(x2, r[3]), 0.03), _g3(Vector2(x, r[3]), 0.03), Vector3.UP)
				x = x2
		rows_mi.mesh = sb.commit(mats)
	var mb := MeshBuilder.new()
	# the paving beside the lanes (aprons before the fronts, thin leftovers). R7: in the surface of the lane it
	# lies by, so it reads as the lane widening; drawn every time, as a lane's surface changes with its houses
	var built := _beside_lanes(false) if StoneRun.on("stone") and hill else {}
	for w in plots.wedges:
		if not built.is_empty() and _hangs(w, built):
			continue
		var wm := "cobble"
		if Plots.apron_reach:
			var ns := plots.nearest_sample(((w[0] as Vector2) + w[1] + w[2]) / 3.0)
			wm = "cobble_warm"
			if ns[0] >= 0 and _lane_looks.has(ns[0]):
				var look: int = (_lane_looks[ns[0]] as PackedInt32Array)[mini(ns[1], (_lane_looks[ns[0]] as PackedInt32Array).size() - 1)]
				if look > 0:
					wm = "lane_%d" % look
		mb.tri(wm, _v3(w[0], _pave_y(w[0]) + 0.036), _v3(w[1], _pave_y(w[1]) + 0.036), _v3(w[2], _pave_y(w[2]) + 0.036), Vector3.UP)
		if (w[2] as Vector2).distance_to(w[3]) > 0.001:
			mb.tri(wm, _v3(w[0], _pave_y(w[0]) + 0.036), _v3(w[2], _pave_y(w[2]) + 0.036), _v3(w[3], _pave_y(w[3]) + 0.036), Vector3.UP)
	if hill:
		_draw_courts(mb)
	if not mats.has("yard_earth"):
		var em := StandardMaterial3D.new()
		var gj = JSON.parse_string(FileAccess.get_file_as_string("res://data/ground.json"))
		var wc: Array = gj.wear.colour if gj is Dictionary and gj.has("wear") else [0.74, 0.66, 0.52]
		em.albedo_color = Color(wc[0], wc[1], wc[2]).darkened(0.12)
		em.roughness = 1.0
		mats["yard_earth"] = em
	_draw_backyards(mb)
	var ym := mats.duplicate()
	for k in _lane_mats:
		ym["lane_%d" % k] = _lane_mats[k]
	yards_mi.mesh = mb.commit(ym)
	_draw_bases()


## The plots as flat coloured slabs (shown when the houses are switched off).
## R10 (v1.182): the outline of a house together with the pieces added to it (its annexes), as one shape; the
## house's own outline if it has none or they cannot be joined. `annexes` gets the pieces that were joined.
func whole_outline(h: Dictionary, annexes: Array = []) -> Array:
	var hi := plots.houses.find(h)
	var shape := PackedVector2Array(h.poly)
	if Geometry2D.is_polygon_clockwise(shape):
		shape.reverse()
	for o in plots.houses:
		if o.kind != "annex" or not o.has("owner") or int(o.owner) != hi:
			continue
		var grown := Geometry2D.offset_polygon(PackedVector2Array(o.poly), 0.06, Geometry2D.JOIN_MITER)   # so the shared wall overlaps and the two join
		if grown.is_empty():
			continue
		var one := []
		for m in Geometry2D.merge_polygons(shape, grown[0]):
			if not Geometry2D.is_polygon_clockwise(m):
				one.append(m)
		if one.size() == 1:
			shape = one[0]
			annexes.append(o)
	return Array(shape)


static var joined_boxes := true              # R10: in the boxes view a house and its annexes are one box; off = flag --splitannex

func _draw_plots() -> void:
	var mb := MeshBuilder.new()
	var in_whole := {}                                         # R10: annexes already drawn as part of their house's box
	if view == "boxes" and joined_boxes:
		for h in plots.houses:
			if h.kind == "annex":
				continue
			var parts := []
			var outline := whole_outline(h, parts)
			if parts.is_empty():
				continue
			var inset := Geometry2D.offset_polygon(PackedVector2Array(outline), -0.12, Geometry2D.JOIN_MITER)
			if inset.size() != 1:
				continue
			var tri := Geometry2D.triangulate_polygon(inset[0])
			if tri.is_empty():
				continue
			var colw := box_colour(h)
			var fyw: float = h.get("floor_y", 0.0)
			var loww: float = float(h.get("low_y", 0.0))
			for o in parts:
				loww = minf(loww, float(o.get("low_y", loww)))
				in_whole[o] = true
			in_whole[h] = true
			loww = (minf(0.0, loww - 0.2) if not hill else loww - 0.2)
			var topy := fyw + float(Uses.cfg.boxes.base) + float(Uses.cfg.boxes.per_floor) * float(h.get("floors", 1))
			var ring: PackedVector2Array = inset[0]
			for k in range(0, tri.size(), 3):
				mb.tri("flat", _v3(ring[tri[k]], topy), _v3(ring[tri[k + 1]], topy), _v3(ring[tri[k + 2]], topy), Vector3.UP, colw)
			for k in ring.size():
				var w0 := _v3(ring[k], topy)
				var w1 := _v3(ring[(k + 1) % ring.size()], topy)
				var wn := (w1 - w0).cross(Vector3.UP).normalized()
				if Geometry2D.is_point_in_polygon(Vector2(w0.x + w1.x, w0.z + w1.z) * 0.5 + Vector2(wn.x, wn.z) * 0.05, ring):
					wn = -wn                                             # (the joined shape is not convex: test which side is outside)
				mb.quad("flat", w0, w1, Vector3(w1.x, loww, w1.z), Vector3(w0.x, loww, w0.z), wn, colw.darkened(0.25))
			mb.box("flat", _v3((h.a + h.b) * 0.5, topy + 0.02) + _v3(h.back) * 0.4, Vector3(float(h.w) - 0.8, 0.08, 0.3), Basis(_v3(h.dir), Vector3.UP, _v3(h.dir).cross(Vector3.UP)), colw.darkened(0.55))
	for h in plots.houses:
		if in_whole.has(h):
			continue
		var col: Color = KIND_COLOURS.get(h.kind, Color.WHITE)
		if h.kind == "annex" and h.has("owner"):
			col = (KIND_COLOURS.get(plots.houses[h.owner].kind, Color.WHITE) as Color).lightened(0.45)
		var own: Dictionary = plots.houses[h.owner] if (h.kind == "annex" and h.has("owner")) else h
		if view in ["uses", "boxes"]:                        # coloured by use (v1.29); boxes view (v1.57)
			col = box_colour(own)
			if h.kind == "annex" and view == "uses":
				col = col.lightened(0.3)
		var q: Array = h.poly
		var cc: Vector2 = h.c
		var top := []
		var cnt := q.size()
		var fy: float = h.get("floor_y", 0.0)
		var low: float = minf(0.0, float(h.get("low_y", 0.0)) - 0.2) if not hill else float(h.get("low_y", 0.0)) - 0.2
		var up := 0.4
		if view == "boxes":                                  # a low box, a little taller for each storey
			up = float(Uses.cfg.boxes.base) + float(Uses.cfg.boxes.per_floor) * float(h.get("floors", 1))
		for k in cnt:
			top.append(_v3((q[k] as Vector2) + (cc - q[k]).normalized() * 0.12, fy + up))
		for k in range(1, cnt - 1):
			mb.tri("flat", top[0], top[k], top[k + 1], Vector3.UP, col)
		for k in cnt:
			var t0: Vector3 = top[k]
			var t1: Vector3 = top[(k + 1) % cnt]
			var nn := (t1 - t0).cross(Vector3.UP).normalized()
			mb.quad("flat", t0, t1, Vector3(t1.x, low, t1.z), Vector3(t0.x, low, t0.z), nn, col.darkened(0.25))
		# a dark bar along the front, so it is clear which way the house faces
		var dir := _v3(h.dir)
		var back := _v3(h.back)
		mb.box("flat", _v3((h.a + h.b) * 0.5, fy + up + 0.02) + back * 0.4, Vector3(float(h.w) - 0.8, 0.08, 0.3), Basis(dir, Vector3.UP, dir.cross(Vector3.UP)), col.darkened(0.55))
	if view == "boxes":                                      # placed services as boxes too, in their own colours
		for sv in services:
			var bc: Array = Households.cfg.services[sv.kind].get("box", [0.8, 0.8, 0.8])
			var pad := float(Households.cfg.services.pad)
			var hgt := float(Uses.cfg.boxes.service)
			mb.box("flat", Vector3(sv.at.x, float(sv.y) + hgt * 0.5, sv.at.y), Vector3(pad * 2.0, hgt, pad * 2.0), Basis.IDENTITY, Color(bc[0], bc[1], bc[2]))
			mb.box("flat", Vector3(sv.at.x, float(sv.y) + hgt + 0.04, sv.at.y), Vector3(pad * 1.2, 0.08, pad * 1.2), Basis(Vector3.UP, PI / 4), Color(bc[0], bc[1], bc[2]).darkened(0.45))
	plots_mi.mesh = mb.commit({"flat": flat_mat})
	plots_mi.visible = not show_houses
	services_node.visible = view != "boxes"


## The colour of a house in the boxes and uses views: its function's colour (data/uses.json).
func box_colour(h: Dictionary) -> Color:
	var uc: Array = Uses.cfg.uses[h.get("use", "home")].colour
	return Color(uc[0], uc[1], uc[2])


## Switch what is shown: houses / boxes (v1.57) / plots / uses.
func set_view(v: String) -> void:
	view = v
	show_houses = view == "houses"
	_view_labels()
	refresh()


func _view_labels() -> void:
	view_btn.text = {"houses": " Showing: houses ", "boxes": " Showing: boxes ", "plots": " Showing: plots only ", "uses": " Showing: uses "}[view]
	boxes_btn.text = " » Boxes view: on  (B) " if view == "boxes" else " Boxes view: off  (B) "


## The palette changed: build every house again in its new colours (the plan is kept).
func repaint() -> void:
	for key in house_nodes.keys():
		house_nodes[key].queue_free()
	house_nodes.clear()
	house_drawn.clear()
	_sync_houses()
	if palette_changed.is_valid():
		palette_changed.call()


var house_drawn := {}                     # A5 (v1.341): house label -> {"spec", "avoid"}: what each standing house was built from


func _sync_houses() -> void:
	var want := {}
	for h in plots.houses:
		if h.has("cottage"):                                    # v1.217: a fixed model: only its level changes it
			h.key = "%s l%d y%.2f" % [str(h.pid), clampi(int(h.get("level", 1)), 1, 2), float(h.cot_y)]
			want[h.key] = h
			continue
		if hill:
			h.key = "%s@%.2f%s%s%s" % [h.key, h.floor_y, h.door_at, str(h.buried), str(h.doors)]
			h.key += " %s" % str(h.use)                          # A2 (v1.341): whole words here and below: by its first letter, woodcutter to
		if Households.on:                                      # winemaker looked like no change, and the house kept its old colour
			h.key += " w:%s" % str(h.wealth)
		h.key += "f%d" % int(h.get("floors", 1))                 # U1: drawn again when it grows a storey
		if RoofTiles.on:                                         # R1: drawn again when the tiled roofs are switched
			h.key += "R"
		if Look.w1_on or Look.w2_on:                             # W1, W2: drawn again when the stone walls are switched
			h.key += "W%d%d" % [int(Look.w1_on), int(Look.w2_on)]
		if StoneRun.on("level1") and house_bare(h):              # H1
			h.key += "L"
		if Play.on:
			h.key += " t:%s%s" % [str(h.use), " c" if Play.colours else ""]
			if Origins.looks:                                    # M2: rebuilt when its stone or roof shows differently
				h.key += " m:%s %s%s" % [look_stone(h), house_roof(h), " b" if house_bare(h) else ""]
			var ps := pot_slots(h.m)                              # V2: rebuilt when its pots change colour
			if not ps.is_empty():
				h.key += "p" + (ps.Terracotta as Color).to_html(false)
		want[h.key] = h
	for key in house_nodes.keys():
		if not want.has(key) or not show_houses:
			house_nodes[key].queue_free()
			house_nodes.erase(key)
			house_drawn.erase(key)
	_drop_sites()
	if hill and show_houses and _bases_sig != _bases_key():          # H2
		_draw_bases()
	if not show_houses:
		return
	for key in want:
		if house_nodes.has(key):
			continue
		var h: Dictionary = want[key]
		if h.has("cottage"):
			house_nodes[key] = _cottage_node(h)
			_house_stage(h, key)
			continue
		var avoid := _neighbour_shade(h, key, want)
		var spec := house_spec(h, key, avoid)
		house_drawn[key] = {"spec": spec.duplicate(true), "avoid": avoid}   # A5: what this house was built from
		house_nodes[key] = build_house.call(spec)
		_house_stage(h, key)
	_stage_new = false


## A3 (v1.342): the scaffold of a house that is gone goes with it (before, it stood on by itself until its time was up).
func _drop_sites() -> void:
	if sites.is_empty():
		return
	var ids := {}
	for h in plots.houses:
		ids[house_id(h)] = true
	for i in range(sites.size() - 1, -1, -1):
		if not ids.has(sites[i].id):
			(sites[i].root as Node).queue_free()
			sites.remove_at(i)


## V1: the shade the nearest neighbour of the same trade shows, for this house not to take as well (-1 = there is none).
func _neighbour_shade(h: Dictionary, key: String, want: Dictionary) -> int:
	var avoid := -1
	if Play.on and Play.colours:
		var near_d := float(Trades.cfg.colours.neighbour_m)
		for k in want:
			var o: Dictionary = want[k]
			if k != key and o.get("use", "") == h.use and o.has("shade") and (o.m as Vector2).distance_to(h.m) < near_d:
				near_d = (o.m as Vector2).distance_to(h.m)
				avoid = int(o.shade)
	return avoid


## What a house is built from: its shape, height, walls, doors and colours as they should be now (the spec for facade.gd). `avoid`: the shade
## its neighbour of the same trade has. In one place, so that the picture check (--redrawcheck) can compare it with how the house was drawn.
func house_spec(h: Dictionary, key: String, avoid := -1) -> Dictionary:
	var P: Dictionary = plots.cfg.palette
	var col := func(c: Array) -> Color:
		return Color(c[0], c[1], c[2])
	var spec := {
		"name": "P" + key, "pos": _v3(h.m), "rot": rad_to_deg(h.yaw), "footprint": h.local, "terrace": true, "eaves": h.eaves,
		"floors": h.floors, "wealth": h.wealth, "seed": h.seed,
		"tint": col.call(P.tints[h.tint]), "trim": col.call(P.trims[h.trim]), "shutter": col.call(P.shutters[h.shutter]),
		"faces": h.faces, "walls": h.walls, "shop": h.use == "shop", "pot_slots": pot_slots(h.m),
	}
	var look := Palette.look(int(h.tint), int(P.tints.size()), int(h.seed))   # the active palette (v1.37)
	for k in look:
		spec[k] = look[k]
	if Play.on and Play.colours:                         # trade colours (v1.59): the function sets the wall colour
		var tc := Trades.colour(h.use, int(h.seed), avoid)
		h["shade"] = int(tc.get("shade", -1))
		if tc.has("tint"):
			spec["tint"] = tc.tint
			if house_bare(h) and bool(Trades.cfg.colours.get("bare_shutters", false)) and str(h.use) != "home":
				spec["shutter"] = (tc.tint as Color).darkened(0.12)   # V1: a bare stone house shows its trade on its shutters
	var ls := look_stone(h)                              # M2: its own stone, and slate if the town had it
	if ls != "":
		spec["stone_tint"] = Origins.tint(ls, float(Origins.cfg.looks.trim_mix))
		var wt := Origins.tint(ls, float(Origins.cfg.looks.get("wall_mix", 0.0)))   # the plaster leans a little to the local stone
		spec["tint"] = (spec.tint as Color) * wt
		if spec.has("ground_tint"):
			spec["ground_tint"] = (spec.ground_tint as Color) * wt
		if house_roof(h) == "slate" and mats.has("roof_slate"):
			spec["mat_roof"] = "roof_slate"
		if house_bare(h):                                 # M4: level 1 is rough stone, no plaster
			spec["bare_tint"] = Origins.tint(ls, 1.0) * float(Lime.cfg.bare_shade)
			if StoneRun.on("level1"):                          # H1: the wall's own colour, apart from the quarry's stone
				spec["bare_tint"] = Look.level1_tint(ls, spec.bare_tint)
				Look.level1_spec(spec, _base_most(h) if hill else 0.0)
	if Uses.cfg.uses[h.use].ground == "workshop":
		var ww: Dictionary = (h.walls as Dictionary).duplicate(true)
		var w0: Dictionary = ww.get(0, {})
		w0["workshop"] = true
		ww[0] = w0
		spec.walls = ww
	if hill:
		spec.pos = _v3(h.m, h.floor_y)
		spec["base_y"] = h.floor_y
		var walls: Dictionary = (spec.walls as Dictionary).duplicate(true)
		for wi in (h.local as Array).size():                 # no pots standing on ground that is not there
			var wd: Dictionary = walls.get(wi, {})
			wd["ground_pots"] = false
			walls[wi] = wd
		if h.door_at != "":
			walls[0]["door_at"] = h.door_at
		for wi in h.buried:
			walls[wi]["bury"] = h.buried[wi]
		for wi in h.doors:
			if h.doors[wi] == "none":
				walls[wi]["door"] = false
			elif "@" in (h.doors[wi] as String):            # "u<metres along>@<floor>": a door on an upper floor (v1.43)
				var dv: String = h.doors[wi]
				walls[wi]["door_u"] = float(dv.get_slice("@", 0).substr(1))
				walls[wi]["door_floor"] = int(dv.get_slice("@", 1))
				walls[wi]["door"] = true
			elif not (walls[wi].has("door") and walls[wi].door == false):
				walls[wi]["door_at"] = h.doors[wi]
		spec.walls = walls
	return spec


## A new family's house goes up in stages (C1): the finished one is hidden until then.
func _house_stage(h: Dictionary, key: String) -> void:
	if stages_on():
		var hid := house_id(h)
		var site = _site_for(hid)
		if site == null and _stage_new and not _built.has(hid):
			var hs := h
			if h.has("cottage"):                                  # v1.217: the site is the house's walls, not its whole yard
				var CM: Dictionary = Cottages.cfg.models[str(h.cottage)]
				hs = h.duplicate()
				hs["poly"] = Cottages.rect(h.cot_at, float(h.cot_yaw), CM.walls)
				hs["floors"] = int(CM.floors[0])
			site = _start_site(hs, key)
		if site != null:
			site.key = key
			(house_nodes[key] as Node3D).visible = false
	_built[house_id(h)] = true


## ---- Country cottages round a cistern (v1.217; rules and numbers: cottages.gd, data/cottages.json)

var _cot_sig := {}                       # cistern -> what the last look for spots round it was worked out for
var cottage_btn: Button
var wall_pts := []                          # L4: the corners of the breakwall being drawn
var wall_why := ""                          # L4: why the wall as drawn may not be built ("" = it may)
var wall_ms := 0
var wall_tint := []                         # W1: squares of water the wall being drawn would make calmer: [[centre, band]]
var wall_tint_ms := 0
var suggest_btn: Button                     # P1: the Test tools setting
var plotdraw_btn: Button                    # plot drawing: the switch "Draw plots: on / off"
var live_btn: Button                        # L2: the live fish switch
var ask_from = null                         # P1: where the mouse was pressed with Suggest plots (null = not dragging)
var ask_preview := {}                       # P1: the stretch the drag would ask for: {"pts", "side"}
var ask_ms := 0                             # P1: how long the last ask took to plan
var cottages_ms := 0                     # what the last look for spots cost


## The cottages (stored plots) that came up round this cistern.
func cottages_of(s: Dictionary) -> Array:
	return Play.fixed.values().filter(func(h): return h.has("cottage") and (h.get("cist", Vector2.INF) as Vector2).distance_to(s.at) < 0.5)


## Look for spots round every cistern that has room, when a lane, a building or a cistern changed. Each new cottage
## is stored and approved at once, so a family moves in as it arrives. Returns how many came up.
func _grow_cottages() -> int:
	if not Cottages.on() or not Cisterns.on() or not WaterLine.on() or not hill or not Towns.on:
		return 0
	var cs := services.filter(func(s): return str(s.kind) == Cisterns.KIND and not s.has("site"))
	if cs.is_empty():
		return 0
	var t0 := Time.get_ticks_msec()
	var ready_lanes := false
	var P: Dictionary = plots.cfg.palette
	var n := 0
	for s in cs:
		var tid := int(s.get("town", 0))
		var others: int = (households.cistern_fed.get(str(s.at), []) as Array).filter(func(id): return not str(id).begins_with("cot:")).size()
		var room: int = Cisterns.serves() - cottages_of(s).size() - others
		if room <= 0:
			continue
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
		if str(_cot_sig.get(str(s.at), "")) == sig:              # nothing has changed round this one
			continue
		_cot_sig[str(s.at)] = sig
		if not ready_lanes:
			_lane_heights()
			ready_lanes = true
		var keep := []
		for h in _planned:                                      # houses that stand and plots that are approved; bare suggestions give way
			if (h.has("pid") or h.has("of_pid") or Play.is_approved(h)) and (h.c as Vector2).distance_to(s.at) < reach + 12.0:
				keep.append(h.poly)
		for id in Play.fixed:
			if Play.fixed[id].has("cottage"):
				keep.append(Play.fixed[id].poly)
		for o in services:
			if (o.at as Vector2).distance_to(s.at) < reach + 20.0:
				keep.append_array(service_shapes(o, float(Households.cfg.services.clear)))
				if Towns.has_piazza(str(o.kind)):
					keep.append(Towns.piazza(o.at))
		var isle := Island.which((s.at as Vector2).x, (s.at as Vector2).y) if land == "island" else 0
		var held := _water_held(_planned)
		var wet := func(at: Array) -> Array:
			var eff := water_efforts(at.map(func(q): return {"at": q, "y": lane_y_at(q), "town": tid}), held, true)
			var res := []
			for k in at.size():
				res.append(float(eff[k]) <= Cisterns.reach() and str(water_by[k]) == Cisterns.KIND and owner_town(at[k], true) == tid
					and (land != "island" or Island.which(at[k].x, at[k].y) == isle))
			return res
		for c in Cottages.plan(s.at, room, pts, plots.half_w, height, keep, wet):
			var h := Cottages.plot(c, (P.tints as Array).size(), (P.trims as Array).size(), (P.shutters as Array).size())
			h["cist"] = s.at
			Play.fixed[str(h.pid)] = h
			Play.approved.append(h.c)
			Play.approved_town.append(tid)
			n += 1
	cottages_ms = Time.get_ticks_msec() - t0
	return n


## The cistern is going: its cottages that stand empty go with it (families keep theirs).
func _drop_cottages(s: Dictionary) -> void:
	for h in cottages_of(s):
		if int(Play.homes.get(str(h.pid), 0)) <= 0:
			Play.unapprove(h.duplicate())
			Cottages.removed.pop_back()                            # the cistern went, not the spot


## The model on its level yard: a rubble base that fills the low side, trodden earth on top, steps down.
func _cottage_node(h: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Cottage"
	var at: Vector2 = h.cot_at
	var yaw := float(h.cot_yaw)
	var CM: Dictionary = Cottages.cfg.models[str(h.cottage)]
	root.position = _v3(at, float(h.cot_y))
	root.rotation.y = yaw
	add_child(root)
	var model := PropKit.add(root, "cottage_%s_%d" % [str(h.cottage), clampi(int(h.get("level", 1)), 1, 2)], Vector3.ZERO)
	var tight := bool(h.get("cot_tight", false))
	if tight:                                                  # no room for the loose things on a tight yard
		var loose := model.find_child("Props", true, false) as Node3D
		if loose != null:
			loose.visible = false
	var r: Array = Cottages.yard_of({"model": str(h.cottage), "tight": tight})
	var w := float(r[1]) - float(r[0])
	var d := float(r[3]) - float(r[2])
	var mid := Vector3((float(r[0]) + float(r[1])) * 0.5, 0.0, (float(r[2]) + float(r[3])) * 0.5)
	var deep := maxf(0.4, float(h.cot_y) - float(h.cot_low)) + 0.7
	var mb := MeshBuilder.new()
	mb.box("rubble", mid + Vector3(0, -deep * 0.5 - 0.02, 0), Vector3(w, deep, d), Basis.IDENTITY, Color.WHITE)
	mb.box("yard_earth", mid + Vector3(0, -0.02, 0), Vector3(w - 0.5, 0.05, d - 0.5), Basis.IDENTITY, Color.WHITE)
	var gap_y := func(x: float, z: float) -> float:             # how far the ground lies below the yard there
		var q := Cottages.spot(at, yaw, x, z)
		return float(h.cot_y) - height(q.x, q.y)
	var sx := float(CM.steps_at)
	var zf := float(r[3])
	if float(gap_y.call(sx, zf + 0.4)) > 0.25:                  # a flight along the front of the base, down to the ground
		var riser := 0.19
		for k in 18:
			var x := sx - 0.3 * (k + 0.5)
			var top := -riser * k
			var g := -float(gap_y.call(x, zf + 0.5))
			if top <= g + 0.06 or x < float(r[0]) - 3.0:
				break
			mb.box("stone", Vector3(x, (top + g) * 0.5 - 0.15, zf + 0.5), Vector3(0.32, top - g + 0.3, 1.0), Basis.IDENTITY, Color(0.80, 0.77, 0.71).darkened(0.03 * (k % 3)))
	for seg in [[float(r[0]), sx - 0.1], [sx + 1.0, float(r[1])]]:   # a low wall where the yard ends in a drop
		var x0 := float(seg[0])
		while x0 < float(seg[1]) - 0.05:
			var x1 := minf(x0 + 1.2, float(seg[1]))
			if float(gap_y.call((x0 + x1) * 0.5, zf + 0.3)) > 0.7:
				mb.box("rubble", Vector3((x0 + x1) * 0.5, 0.2, zf - 0.17), Vector3(x1 - x0, 0.44, 0.34), Basis.IDENTITY, Color.WHITE)
				mb.box("stone", Vector3((x0 + x1) * 0.5, 0.45, zf - 0.17), Vector3(x1 - x0 - 0.02, 0.08, 0.42), Basis.IDENTITY, Color(0.80, 0.77, 0.71))
			x0 = x1
	# where the hill stands above the yard: a retaining wall along that side
	var c0 := [Vector2(r[0], r[3]), Vector2(r[1], r[3]), Vector2(r[1], r[2]), Vector2(r[0], r[2])]
	for e in 4:
		var p: Vector2 = c0[e]
		var q: Vector2 = c0[(e + 1) % 4]
		var dir := (q - p).normalized()
		var out := Vector2(dir.y, -dir.x)
		if out.dot((p + q) * 0.5 - Vector2(mid.x, mid.z)) < 0.0:
			out = -out
		var bas := Basis(Vector3(dir.x, 0, dir.y), Vector3.UP, Vector3(dir.x, 0, dir.y).cross(Vector3.UP))
		var parts := maxi(1, int(ceil(p.distance_to(q) / 0.9)))
		var long := p.distance_to(q) / parts
		for k in parts:
			var m := p + dir * long * (k + 0.5)
			var o1 := m + out * 0.5
			var up := -float(gap_y.call(o1.x, o1.y))
			if up < 0.12:
				continue
			var th := up + 0.22
			mb.box("rubble", Vector3(m.x, th * 0.5 - 0.1, m.y) + Vector3(out.x, 0, out.y) * 0.12, Vector3(long + 0.02, th + 0.2, 0.4), bas, Color.WHITE)
			mb.box("stone", Vector3(m.x, th + 0.03, m.y) + Vector3(out.x, 0, out.y) * 0.12, Vector3(long - 0.02, 0.08, 0.48), bas, Color(0.80, 0.77, 0.71))
	var mi := MeshInstance3D.new()
	mi.mesh = mb.commit(mats)
	root.add_child(mi)
	return root


func _ribbon(mb: MeshBuilder, pts: PackedVector2Array, half: float, y: float, col: Color) -> void:
	for i in pts.size() - 1:
		var t := (pts[i + 1] - pts[i]).normalized()
		var n := Vector2(-t.y, t.x) * half
		var y0 := height(pts[i].x, pts[i].y) + y
		var y1 := height(pts[i + 1].x, pts[i + 1].y) + y
		mb.quad("preview", _v3(pts[i] - n, y0), _v3(pts[i] + n, y0), _v3(pts[i + 1] + n, y1), _v3(pts[i + 1] - n, y1), Vector3.UP, col)


func _dot(mb: MeshBuilder, p: Vector2, r: float, col: Color) -> void:
	mb.box("preview", _g3(p, 0.14), Vector3(r, 0.06, r), Basis(Vector3.UP, PI / 4), col)


## The path being drawn, the spot under the mouse, and (in delete mode) the lane that a click
## would remove.
func _draw_preview() -> void:
	if tool == "draw" and not drawing.is_empty():           # plan Q1
		FreezeLog.cause("a lane being drawn")
	_depth_shade_show()                                       # H2
	var mb := MeshBuilder.new()
	var hw := plots.half_w
	if tool == "place" and Towns.is_piazzetta(place_kind):     # B1: the square as it will be, white if it may be built, red if not
		_piazzetta_preview(mb)
	if tool == "place" and place_kind == "breakwall":          # L4: the breakwall as it will be
		_wall_preview(mb)
	if tool == "place" and place_kind == "quay":               # Q1
		quays().preview(mb)
	if tool == "place" and place_kind == "pier":               # H1: the pier as it will be
		_pier_preview(mb)
	if tool == "draw":
		var pts := drawing.duplicate()
		var closing := false
		if _hover_ok:
			var sn := plots.snap(_hover, drawing)
			closing = sn.kind == "close"
			var lead := entrance_lead(sn.point, cart_mode) if sn.kind == "free" else {}   # plan P2
			if lead.has("point"):
				sn = {"kind": "entrance", "point": lead.point}
			if not closing:
				pts.append(sn.point)
			_dot(mb, sn.point, 1.5 if sn.kind != "free" else 0.9,
				Color(0.95, 0.2, 0.15, 0.95) if lead.has("refuse") else (Color(1.0, 0.85, 0.2, 0.95) if sn.kind != "free" else Color(1, 1, 1, 0.9)))
		for s in services:                                      # plan P2: while a road is drawn, a model piazza's entrances show
			for E in piazza_entrances(s):
				var side := Vector2(-(E.out as Vector2).y, (E.out as Vector2).x) * float(E.width) * 0.5
				var ecol := Color(0.3, 0.9, 0.35, 0.95) if bool(E.level) else Color(1.0, 0.85, 0.2, 0.95)
				if cart_mode and not bool(E.level):
					ecol = Color(0.6, 0.6, 0.6, 0.6)
				for k in 5:
					_dot(mb, (E.foot as Vector2) + side * (k / 2.0 - 1.0), 0.55, ecol)
				_dot(mb, (E.foot as Vector2) + (E.out as Vector2) * 1.6, 0.9, ecol)
		if cart_mode:                                           # carts plan D1: the cart roads already there, marked while the tool is picked
			for li in mini(plots.lines.size(), plots.paths.size()):
				if bool(plots.paths[li].get("cart", false)):
					_ribbon(mb, plots.lines[li].pts, 0.35, 0.3, Color(1.0, 0.95, 0.55, 0.9))
			if _hover_ok and drawing.is_empty():
				note = cart_refusal([], _hover)
		if pts.size() >= 2:
			var rr := route_round(pts, closing)                     # R2: the preview is the lane as it will really run
			_ribbon(mb, Plots.smooth(rr.pts, closing, 0.5), hw, 0.1, Color(1, 1, 1, 0.45))
			if cart_mode:
				note = "" if (rr.bad as Array).is_empty() else _route_why(rr)   # the reason stays in the panel while the stretch is red
				if note == "":
					var cl := CartRoads.check_line(rr.pts)
					note = "Cart road so far: %.0f m, steepest climb 1 m in %.0f m. Enter or a right-click finishes." % [_path_len(rr.pts), 1.0 / maxf(float(cl.climb), 0.02)]
				if game_ui and game_ui.strip_hint:
					game_ui.strip_hint.text = tool_hint()
			for bad in rr.bad:                                      # no way round: red, and the path cannot be finished
				_ribbon(mb, PackedVector2Array([bad[0], bad[1]]), hw, 0.16, Color(0.95, 0.15, 0.1, 0.75))
		for p in drawing:
			_dot(mb, p, 0.8, Color(0.15, 0.15, 0.15, 0.9))
	elif (tool == "approve" or tool == "paint") and _hover_ok:
		var r := float(Play.cfg.approve.radius)
		var ring := Color(0.45, 0.95, 0.45, 0.9) if brush_add else Color(0.95, 0.35, 0.25, 0.9)
		if tool == "paint":                                    # the ring takes the function's colour
			var fc: Array = Uses.cfg.uses[brush_use].colour
			ring = Color(fc[0], fc[1], fc[2], 0.95)
		for k in 24:
			var a0 := TAU * k / 24.0
			var a1 := TAU * (k + 1) / 24.0
			var p0 := _hover + Vector2(cos(a0), sin(a0)) * r
			var p1 := _hover + Vector2(cos(a1), sin(a1)) * r
			var q0 := _hover + Vector2(cos(a0), sin(a0)) * (r - 0.3)
			var q1 := _hover + Vector2(cos(a1), sin(a1)) * (r - 0.3)
			mb.quad("preview", _g3(p0, 0.2), _g3(p1, 0.2), _g3(q1, 0.2), _g3(q0, 0.2), Vector3.UP, ring)
	elif tool == "place" and not _ghost.is_empty():           # issue 14: the building's footprint where a click would put it
		var ok := str(_ghost.why) == ""
		var gc: Array = (Play.cfg.get("place", {}) as Dictionary).get("ok_colour" if ok else "no_colour", [0.4, 0.95, 0.45, 0.5] if ok else [0.95, 0.3, 0.25, 0.5])
		var col := Color(gc[0], gc[1], gc[2], gc[3])
		var sq := service_shape(_ghost)
		var lift := 0.25
		var two_ghost := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, cc: Color) -> void:
			mb.quad("ghost", a, b, c, d, Vector3.UP, cc)
			mb.quad("ghost", d, c, b, a, Vector3.UP, cc)
		if _ghost.has("dir") and str(_ghost.kind) == "dockhouse":   # H3: over the water, at the deck's height
			var dy := float(harbour_cfg().deck_above_water) + 0.15
			for k in 4:
				var a2: Vector2 = sq[k]
				var b2: Vector2 = sq[(k + 1) % 4]
				var n2 := (b2 - a2).orthogonal().normalized() * 0.18
				mb.quad("ghost", Vector3(a2.x - n2.x, dy, a2.y - n2.y), Vector3(a2.x + n2.x, dy, a2.y + n2.y), Vector3(b2.x + n2.x, dy, b2.y + n2.y), Vector3(b2.x - n2.x, dy, b2.y - n2.y), Vector3.UP, Color(col.r, col.g, col.b, 0.95))
			mb.quad("ghost", Vector3(sq[0].x, dy, sq[0].y), Vector3(sq[1].x, dy, sq[1].y), Vector3(sq[2].x, dy, sq[2].y), Vector3(sq[3].x, dy, sq[3].y), Vector3.UP, col)
			mb.quad("ghost", Vector3(sq[3].x, dy, sq[3].y), Vector3(sq[2].x, dy, sq[2].y), Vector3(sq[1].x, dy, sq[1].y), Vector3(sq[0].x, dy, sq[0].y), Vector3.UP, col)
			sq = []
		for k in sq.size():
			var a: Vector2 = sq[k]
			var b: Vector2 = sq[(k + 1) % sq.size()]
			var nn := Vector2(-(b - a).y, (b - a).x).normalized() * 0.18
			mb.quad("ghost", _g3(a - nn, lift), _g3(a + nn, lift), _g3(b + nn, lift), _g3(b - nn, lift), Vector3.UP, Color(col.r, col.g, col.b, 0.95))
		if sq.size() == 4:
			mb.quad("ghost", _g3(sq[0], lift - 0.05), _g3(sq[1], lift - 0.05), _g3(sq[2], lift - 0.05), _g3(sq[3], lift - 0.05), Vector3.UP, col)
			mb.quad("ghost", _g3(sq[3], lift - 0.05), _g3(sq[2], lift - 0.05), _g3(sq[1], lift - 0.05), _g3(sq[0], lift - 0.05), Vector3.UP, col)
		if _ghost.has("ramp"):                                  # W2: the ramp itself where it would stand, and the way to what it joins
			var rd: Vector2 = _ghost.ramp[1]
			var rs := rd.orthogonal() * float(harbour_cfg().slipway.solid_half)
			var ry := float(harbour_cfg().deck_above_water) + 0.12
			var r0: Vector2 = _ghost.ramp[0]
			var r1 := r0 + rd * 7.0
			two_ghost.call(_v3(r0 - rs, ry), _v3(r0 + rs, ry), _v3(r1 + rs, ry - 2.1), _v3(r1 - rs, ry - 2.1), col)
			var way: Dictionary = _ghost.joins
			if not way.is_empty():
				var wl: PackedVector2Array = way.line
				for k in wl.size() - 1:
					var n0 := (wl[k + 1] - wl[maxi(k - 1, 0)]).normalized().orthogonal() * float(RampJoin.cfg().half)
					var n1 := (wl[mini(k + 2, wl.size() - 1)] - wl[k]).normalized().orthogonal() * float(RampJoin.cfg().half)
					two_ghost.call(_v3(wl[k] - n0, way.ys[k] + 0.2), _v3(wl[k] + n0, way.ys[k] + 0.2), _v3(wl[k + 1] + n1, way.ys[k + 1] + 0.2), _v3(wl[k + 1] - n1, way.ys[k + 1] + 0.2), col)
		if can_turn(str(_ghost.kind)):                          # the front: a short white bar on the side it faces (turn 0 = towards +z)
			var fwd := Vector2(0, 1).rotated(-int(_ghost.turn) * PI * 0.5)
			var reach := float(svc_half(str(_ghost.kind))[(int(_ghost.turn) + 1) % 2])
			if _ghost.has("face"):                               # R8: the door's side, whichever way it was turned
				fwd = door_dir(str(_ghost.kind), svc_yaw(_ghost))
				var dd: Array = Households.cfg.services[str(_ghost.kind)].get("door", [0, 1])
				reach = float(svc_half(str(_ghost.kind))[0 if absf(float(dd[0])) > 0.5 else 1])
			var fc: Vector2 = (_ghost.at as Vector2) + fwd * (reach + 0.6)
			var side := Vector2(-fwd.y, fwd.x) * 1.2
			mb.quad("ghost", _g3(fc - side, lift), _g3(fc + side, lift), _g3(fc + side + fwd * 0.5, lift), _g3(fc - side + fwd * 0.5, lift), Vector3.UP, Color(1, 1, 1, 0.9))
	elif tool == "delete" and _hover_ok:
		var n := plots.nearest(_hover)
		if n.path >= 0 and n.dist < 3.0:
			_ribbon(mb, plots.lines[n.path].pts, hw, 0.1, Color(0.95, 0.15, 0.1, 0.6))
	var ph = picked_house()
	if ph != null:                                           # the house whose function is being chosen: a bright outline
		var q: Array = whole_outline(ph) if joined_boxes else ph.poly   # R10: round the house and its annexes together
		var lift: float = float(ph.get("floor_y", 0.0)) + (0.5 if show_houses else float(Uses.cfg.boxes.base) + float(Uses.cfg.boxes.per_floor) * float(ph.get("floors", 1)) + 0.1)
		for k in q.size():
			var a: Vector2 = q[k]
			var b: Vector2 = q[(k + 1) % q.size()]
			var n := Vector2(-(b - a).y, (b - a).x).normalized() * 0.22
			mb.quad("preview", _v3(a - n, lift), _v3(a + n, lift), _v3(b + n, lift), _v3(b - n, lift), Vector3.UP, Color(1.0, 0.9, 0.2, 0.95))
		mb.box("preview", _v3(ph.c, lift + float(ph.floors) * 3.0 + 4.0 if show_houses else lift + 1.2), Vector3(1.1, 1.1, 1.1), Basis(Vector3.UP, PI / 4) * Basis(Vector3.RIGHT, PI / 4), Color(1.0, 0.9, 0.2, 0.95))
	preview_mi.mesh = mb.commit({"preview": preview_mat, "ghost": ghost_mat})


# ---------------------------------------------------------------- mouse and keys

func _ground_under(pos: Vector2) -> bool:
	var g = cam.call("ground_under", pos)          # the camera knows the shape of the ground
	if g == null:
		_hover_ok = false
		return false
	var p: Vector3 = g
	if tool == "place" and (place_kind in ["pier", "breakwall", "quay"] or (place_kind == "dockhouse" and dockhouse_fixed())) and p.y < 0.0:   # H1: over the sea the pointer is on the water, not on the sea bed under it
		var ro: Vector3 = cam.project_ray_origin(pos)
		var rd: Vector3 = cam.project_ray_normal(pos)
		if rd.y < -0.01:
			p = ro + rd * (ro.y / -rd.y)
	_hover = Vector2(p.x, p.z)
	_hover_ok = (absf(p.x) < 380.0 and absf(p.z) < 380.0) or (land == "island" and Island.which(p.x, p.z) >= 0)   # Adam's bug: Palmaria and Giannutri lie beyond 380 m
	return _hover_ok


func _unhandled_input(e: InputEvent) -> void:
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
			if e.button_index == MOUSE_BUTTON_RIGHT and (wall_finish() or quays().finish()):
				pass                                                # L4: a right-click finishes the breakwall
			elif e.button_index == MOUSE_BUTTON_RIGHT and (piazzetta_again() or pier_again()):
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
				if not wall_finish() and not quays().finish():      # L4, Q1
					finish_path()
			KEY_BACKSPACE:
				if not wall_undo() and not quays().undo():          # L4, Q1
					undo_point()
			KEY_ESCAPE:
				if wall_again() or quays().again() or piazzetta_again() or pier_again():   # B5, H1, L4: the first Esc starts the piazzetta, pier or breakwall again, the next leaves the tool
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
				if tool == "select" and Track.stop():               # plan T3: Esc also stops showing a good on the map
					return
				if Play.on and tool != "select":                    # issue 2: Esc always comes back to the neutral tool
					set_tool("select")
			KEY_B:
				set_view("houses" if view == "boxes" else "boxes")
			KEY_R, KEY_T:
				if tool == "place" and can_turn(place_kind) and not (e.ctrl_pressed or e.meta_pressed):   # issue 14: turn the building to be placed
					place_turn = (place_turn + (1 if e.keycode == KEY_R else 3)) % 4
					_ghost = {}
					if _hover_ok:
						_update_ghost()
					_draw_preview()
			KEY_V:
				if quays().drawing():                                 # D3: the quay's next stretch straight or curved
					quays().bend(not quays().curved)
			KEY_Z:
				if e.ctrl_pressed or e.meta_pressed:
					undo_point()
			KEY_S:
				if (e.ctrl_pressed or e.meta_pressed) and Play.on:   # v1.141: quick save to slot 1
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
	if tool == "place":
		var spot := place_spot(place_kind, _hover)              # issue 14: against the nearest lane, as the ghost showed
		if not second_question(place_kind, spot).is_empty():    # B4: a spring near a town: a new town, or a second well for it?
			_ask_second(spot)
			return
		var again: bool = not _take_warn.is_empty() and str(_take_warn.kind) == place_kind and (_take_warn.at as Vector2).distance_to(_hover) <= float(Play.cfg.approve.take_again)
		note = place_service(place_kind, spot, again)         # a second click on the same spot agrees to give the plots up (F3)
		_ghost = {}
		if note == "":
			note = "Placed a %s." % Households.cfg.services[place_kind].name
		_status()
		return
	if tool == "delete" and remove_service(_hover):
		return
	if tool == "draw":
		var sn := plots.snap(_hover, drawing)
		if sn.kind == "close":
			var rc := route_round(drawing, true)                   # R2
			if not (rc.bad as Array).is_empty():
				note = _route_why(rc)
				_draw_preview()
				_status()
				return
			plots.add_path(rc.pts, true, cart_mode)
			drawing = []
			refresh()
			return
		var lead := entrance_lead(sn.point, cart_mode) if sn.kind == "free" else {}   # plan P2: a model piazza takes roads at its entrances only
		if lead.has("refuse"):
			note = str(lead.refuse)
			if game_ui:
				game_ui.toast(note)
			_draw_preview()
			_status()
			return
		if lead.has("point"):
			sn = {"kind": "entrance", "point": lead.point}
			note = str(lead.words)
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
		drawing.append(sn.point)
		# ending on an existing lane finishes the path there (a junction)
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
			refresh()


## The function tool (v1.33; a picker since v1.57): a click on a house opens a small list of
## what it can be, with its present function marked. The rules (uses.gd) say what it can take.
func _click_use() -> void:
	if RealCarry.on and Play.on and live_view != null:         # RC5: a carrier on the lane: its small card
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
			dock_tab = "found" if bool(mb.loaded) else "boats"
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
		note = "No house or building there."
		close_picker()
		_status()
		return
	picked = h.m
	note = ""
	if Play.on:
		show_town(int(h.get("town", 0)))                       # the top bar shows the town of the house clicked (F1)
	_fill_picker()
	_draw_preview()
	_status()


## The functions offered for a house, in order.
func function_list() -> Array:
	return Play.cfg.functions if Play.on else Uses.cfg.order


## What the Place button offers.
func service_order() -> Array:
	return Play.cfg.services if Play.on else Households.cfg.services.order


## The house being chosen for, as it stands now (null if it has gone).
func picked_house():
	if picked == null:
		return null
	return Uses.house_near(plots.houses, picked)


## Give the picked house a function (a click in the picker). Returns "" or why not.
func choose_function(use: String) -> String:
	var h = picked_house()
	if h == null:
		return "No house is chosen."
	var why := Uses.choose(plots.houses, h, use)
	if why != "":
		note = "Not a %s: %s." % [Uses.cfg.uses[use].one, why]
		_fill_picker()
		_status()
		return why
	note = "This house is now %s." % Uses.cfg.uses[use].now
	refresh(plan_stale())                                    # F1: planning never looks at functions: plan again only if its inputs changed since the last plan
	return ""


func close_picker() -> void:
	picked = null
	popup_at = null
	if picker:
		picker.visible = false
	_draw_preview()


func _refit_card() -> void:
	if picker == null or not picker.visible or picked_house() == null:
		return
	HouseCard.fit(picker_box, get_viewport().get_visible_rect().size.y)
	picker.reset_size()


## Fill the picker for the picked house: one line per function, the present one marked, those
## it cannot take greyed with the reason.
func _fill_picker() -> void:
	var h = picked_house()
	if picker == null:
		return
	if h == null:
		if carrier_open.is_empty():                              # RC5: a carrier's card stays open when the town is worked out again
			picker.visible = false
		return
	carrier_open = {}
	for c in picker_box.get_children():
		picker_box.remove_child(c)
		c.queue_free()
	picker_box.custom_minimum_size.x = 0
	popup_at = Vector3(h.c.x, lane_y_at(h.m) + 3.0, h.c.y) if h.has("c") else _g3(h.m, 3.0)
	popup_half = maxf(float(h.get("w", 8.0)), float(h.get("d", 8.0))) * 0.5 + 1.0
	if Play.on:                                              # beside the house, wherever it is on the screen (GameUI moves it)
		picker.set_anchors_preset(Control.PRESET_TOP_LEFT)
		picker.grow_horizontal = Control.GROW_DIRECTION_END
		picker.grow_vertical = Control.GROW_DIRECTION_END
		var cid := house_id(h)                                  # overnight 9: the house card, after Adam's mockup
		if cid != _card_for:
			card_tab = 0
			_card_for = cid
		picker.add_theme_stylebox_override("panel", HouseCard.frame_style(true))
		HouseCard.fill(self, h, picker_box, card_tab)
		if RealCarry.on and str(h.get("use", "home")) == "fishing" and h.has("pid"):   # RC4: where the catch goes
			deliver_row(picker_box, h)
		if h.has("pid") and Trades.cfg.trades.has(str(h.get("use", "home"))):   # mules plan C1: a maker's house can have a mule of its own
			mule_lock_row(picker_box, int(house_town.get(cid, 0)), Carrying.key_house(cid), func(): _fill_picker())
		HouseCard.fit(picker_box, get_viewport().get_visible_rect().size.y)
		picker.visible = true
		picker.reset_size()
		if HouseCard.is_new():                                  # v1.286: once the wrapped lines know their width, fit the height again
			_refit_card.call_deferred()
		return
	var title := GameUI.style_label(Label.new(), "heading")
	title.text = (Uses.cfg.uses[h.use].now as String).capitalize()
	picker_box.add_child(title)
	var head := GameUI.style_label(Label.new(), "text")
	head.text = house_lines(h)
	picker_box.add_child(head)
	var hid := house_id(h)                                   # M6: approve its upgrade
	if Play.on and Upgrades.ready.has(hid):
		var ub := GameUI.style_button(_button(picker_box, " Upgrade to level %d " % int(Upgrades.ready[hid].level), "Approve this house's move up a level. The town pays the cost from its stock.", func():
			var why := approve_upgrade(hid)
			if game_ui:
				game_ui.toast("The house moved up a level." if why == "" else why)
			_fill_picker()), true)
		ub.name = "UpgradeHouse"
	var ask := GameUI.style_label(Label.new(), "quiet")
	ask.text = "Its function"
	picker_box.add_child(ask)
	var fn_box: Container = picker_box                      # M6: with many functions, two columns, so the list clears the bottom bar
	if function_list().size() > 8:
		var grid := GridContainer.new()
		grid.columns = 2
		grid.name = "FunctionGrid"
		picker_box.add_child(grid)
		fn_box = grid
	for use in function_list():
		var why := Uses.can(h, use)
		var b := GameUI.style_button(_button(fn_box, "", str(Uses.cfg.uses[use].tip), func(): choose_function(use)), use == h.use)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.text = (" »  %s   (chosen) " if use == h.use else "     %s ") % Uses.cfg.uses[use].pick
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		GameUI.set_icon(b, str(GameUI.cfg.icons.jobs.get(use, "")), int(GameUI.cfg.icons.job))
		if why != "":
			b.disabled = true
			b.text = " x  %s: %s " % [Uses.cfg.uses[use].pick, why]
	GameUI.style_button(_button(picker_box, " Close  (Esc) ", "Close this list. The house keeps its function.", close_picker))
	picker.visible = true


## What comes back when a thing is taken away. D3: a quay, pier or breakwall gives back part of what was paid for it (its button said
## "0 coin back").
func _back_words(s: Dictionary) -> String:
	var share := float(Coin.cfg.refund_share)
	var back := {"coin": int(floor(Coin.cost(s.kind) * share))}
	match str(s.kind):
		"quay": back = Quay.back(s.get("paid", {}), share)
		"pier": back = Piers.back(s.get("paid", {}), share)
		"breakwall": back = Breakwall.back(s.get("paid", {}), share)
	var words := Piers.price(back)
	return words if words != "free" else "0 coin"


## The pop-up for a placed building (U1): what it is, whom it serves, and a button to take it away.
func _fill_service_popup(s: Dictionary) -> void:
	if picker == null:
		return
	carrier_open = {}
	picker.add_theme_stylebox_override("panel", GameUI.panel_style(true))   # overnight 9: the house card has its own frame and width
	picker_box.custom_minimum_size.x = 0
	_card_for = ""
	for c in picker_box.get_children():
		picker_box.remove_child(c)
		c.queue_free()
	Households.ready()
	var sc: Dictionary = Households.cfg.services[s.kind]
	popup_at = Vector3(s.at.x, float(s.get("y", height(s.at.x, s.at.y))) + 2.0, s.at.y)
	popup_half = 2.5
	if Play.on:
		picker.set_anchors_preset(Control.PRESET_TOP_LEFT)
		picker.grow_horizontal = Control.GROW_DIRECTION_END
		picker.grow_vertical = Control.GROW_DIRECTION_END
	var title := GameUI.style_label(Label.new(), "heading")
	title.text = (sc.name as String).capitalize()
	picker_box.add_child(title)
	var body := GameUI.style_label(Label.new(), "text")
	if Play.on and not s.has("site"):
		show_town(int(s.get("town", 0)))                       # the top bar shows the town of the thing clicked (F1)
	var n: Array = shown().get("needs", {}).get(str(sc.serves), [0, 0])
	body.text = "Serves: %s" % str(sc.serves)
	if int(n[1]) > 0:                                        # M4: only for a building that meets a need counted this way
		body.text += "\nIn the whole town %d of %d families have %s in reach." % [int(n[0]), int(n[1]), str(sc.serves)]
	if Play.on and Towns.books.size() > 1 and not Towns.is_well(str(s.kind)):
		body.text += "\nBelongs to %s." % str(Towns.book(int(s.get("town", 0))).name)
	if s.has("site"):                                          # a town being founded (T2)
		var w := Founding.wants(s.site)
		var F: Dictionary = Founding.cfg()
		body.text = "The site of a new town.\nStone: %d of %d brought. Coin: %d of %d brought." % [int(s.site.stone), int(F.stone) + int(s.site.get("level_stone", 0)), int(s.site.coin), int(F.coin)]
		if int(s.site.get("level_stone", 0)) > 0:               # L1
			body.text += "\nThe ground slopes here: levelling the piazza takes %d of that stone." % int(s.site.level_stone)
		var fbk := Towns.book(int(s.site.get("from", 0)))
		if bool(s.site.get("boat", false)):                      # J3
			var onway := Voyages.list.filter(func(v): return (v.site as Vector2).distance_to(s.at) < 0.5)
			body.text += "\nIts goods come by boat from %s." % str(fbk.name)
			for v in onway:
				body.text += "\nOn its way: %s. It lands in %d day%s." % [Voyages.words(str(v.boat), v.cargo, int(v.settlers)), int(v.days), "" if int(v.days) == 1 else "s"]
			if onway.is_empty():
				body.text += "\nNo boat is on its way. Load one at a dock of %s, then click this site and send it here." % str(fbk.name)
			body.text += "\nWhen it has everything the well and piazza are built, and the settler families the boats brought move here."
		elif true:
			body.text += "\nEach rent day carriers bring up to %d stone and %d coin from %s along the lanes." % [int(F.stone_per_day), int(F.coin_per_day), str(fbk.name) if str(fbk.name) != "" else "the old town"]
			if not site_connected(s):
				body.text += "\nNO LANE joins this site to that town, so nothing can be carried. Draw one with Roads."
			elif int(w.stone) > 0 and int(fbk.stock.get("stone", 0)) == 0:
				body.text += "\nThat town has no stone to send: it needs quarry families."
			body.text += "\nWhen it has everything the well and piazza are built, and up to %d families with no job move here." % int(F.settlers)
	elif Towns.is_well(str(s.kind)) and Play.on and bool(Towns.cfg.town_levels.on) and bool(GameUI.cfg.house_card.get("well_card", true)):   # issue 17: the town card
		title.visible = false
		body.text = ""
		body.visible = false
		picker.add_theme_stylebox_override("panel", HouseCard.frame_style())
		HouseCard.well(self, int(s.get("town", 0)), picker_box)
	elif Towns.is_well(str(s.kind)) and Play.on:                # each town's own numbers (T2)
		body.text = town_lines(int(s.get("town", 0)))
		if bool(Towns.cfg.town_levels.on):                        # G8: the town's level and perks
			body.text += "\n\n" + Towns.level_lines(Towns.book(int(s.get("town", 0))), town_counts(int(s.get("town", 0))), town_kinds(int(s.get("town", 0))))
	if s.kind == "pier":                                       # H1
		var hb := harbour_of(s)
		var docks := 0
		for o in hb.things:
			docks += 1 if str(o.kind) == "dock" else 0
		body.text = "A pier%s, %.1f m long, %s. Fishing families near it land their whole catch here, as at a dock.\nIts harbour: %.0f m of deck in all (%s%d pier%s joined together).%s" % [
			(" of " + str(Towns.book(int(s.get("town", 0))).name)) if Play.on and str(Towns.book(int(s.get("town", 0))).name) != "" else "", Piers.length(int(s.get("n", 1))),
			"built out from the shore" if str(s.get("from", "shore")) == "shore" else "built out from a dock or pier",
			float(hb.metres), "the dock and " if docks > 0 else "", int(hb.piers), "" if int(hb.piers) == 1 else "s",
			("\nIt cost %s; taking it away gives %s back." % [Piers.price(s.paid), Piers.price(Piers.back(s.paid, float(Coin.cfg.refund_share)))]) if s.has("paid") else ""]
	if s.kind == "pier" and Play.on and berths_on and land == "island":   # H2
		docks_by_town()
		body.text += "\n" + berth_words(int(s.get("town", 0)))
	if str(s.kind) == "quay" and s.has("poly"):                # Q3
		body.text = "A stone quay, %.0f m along the water, %.0f m² of paving. %s%s" % [Quay.length(s.pts), float(s.area), moorings().room_words(quays().hosts(s)) if HarbourMaster.on() else "",
			("\nIt cost %s; taking it away gives %s back." % [Piers.price(s.paid), Piers.price(Quay.back(s.paid, float(Coin.cfg.refund_share)))]) if s.has("paid") else ""]
	if (s.kind == "dock" or (s.kind in ["pier", "quay"] and _dock_of(int(s.get("town", 0))) == s)) and Play.on and not s.has("site"):   # J4; H2: a town's first pier is its dock
		Routes.ready()
		body.text = "The %s of %s: its boats, its routes to your other towns, and boats to found a new town." % [str(s.kind), str(Towns.book(int(s.get("town", 0))).name) if str(Towns.book(int(s.get("town", 0))).name) != "" else "this town"]
		if berths_on and land == "island":                       # H2
			docks_by_town()
			body.text += "\n" + berth_words(int(s.get("town", 0)))
	if str(s.kind) == "breakwall" and s.has("pts"):            # G5
		for e in breakwalls().all():
			if e[0] == s:
				body.text += "\n" + breakwalls().words(e[1])
	if str(s.kind) == "quay" and s.has("poly") and not quays().joined(s):   # D3
		body.text += "\n" + str(Quay.cfg.words.no_way)
	if s.has("outpost") and Play.on:                           # J5
		var oo: Dictionary = s.outpost
		var ob := Towns.book(int(oo.home))
		var oab := outpost_ends(s)
		var owhy := Outposts.cannot(oo, outpost_metres(s), jobless_homes(int(oo.home)).size(), int(ob.purse))
		body.text = "%s of %s. Nobody lives here.\nEach morning a %s ferries %d worker famil%s out from the town's dock;\neach evening it brings them home with the day's %s (%d each), into %s's stock.\nThe boat costs %d coin a day.\n%s%s" % [
			str(Outposts.cfg.kinds[oo.kind].name).capitalize(), str(ob.name), str(Outposts.cfg.boats[oo.boat].name), int(oo.workers), "y" if int(oo.workers) == 1 else "ies",
			str(Outposts.cfg.kinds[oo.kind].good), int(Outposts.cfg.kinds[oo.kind].per_worker), str(ob.name), int(Outposts.cfg.boats[oo.boat].upkeep), Outposts.words(oo), "" if owhy == "" else "\nToday: " + owhy]
	if s.kind == "trade_post" and Play.on:                    # J6
		body.text = "Trade with ships from beyond the islands. Coin and goods go to %s only.\n%s" % [str(Towns.book(int(s.get("town", 0))).name) if str(Towns.book(int(s.get("town", 0))).name) != "" else "this town", TradePost.lines(Towns.book(int(s.get("town", 0))))]
	if s.kind == "fish_stall":
		body.text += fish_lines()
	elif Trades.cfg.stalls.has(s.kind) and Trades.cfg.goods[Trades.cfg.stalls[s.kind].good].has("maker"):   # the other foods' stalls (G1)
		body.text += "\n" + good_lines(str(Trades.cfg.stalls[s.kind].good))
	if s.kind == "wood_store" and wood_lines() != "":
		body.text += "\n" + wood_lines()
	if Origins.on and s.has("stone"):                          # M1
		body.text += "\nBuilt of %s." % Origins.name_of(str(s.stone))
	if str(s.kind) == "lime_kiln" and Play.on:                # M4
		var kb := Towns.book(owner_town(s.at))
		var kl: Dictionary = kb.get("kiln_last", {})
		body.text += "\nThe town holds %d lime. Yesterday its kilns made %d lime from %d stone and %d wood." % [int(kb.stock.get("lime", 0)), int(kl.get("made", 0)), int(kl.get("stone", 0)), int(kl.get("wood", 0))]
		if str(kl.get("why", "")) != "":
			body.text += "\n%d kiln%s stood idle: %s." % [int(kl.idle), "" if int(kl.idle) == 1 else "s", str(kl.why)]
		if not Lime.on:
			body.text += "\nLime is switched off in Test tools: the kiln does nothing."
	if str(s.kind) == "boatyard" and Play.on:                 # S3
		var ytid := int(s.get("town", 0))
		var yb := boat_book(ytid)
		var wrights := boatwrights(ytid).size()
		body.text = "Builds boats for %s.\nThe town's boats: %s." % [str(yb.name), Boatyard.words(yb, boats_used(ytid))]
		body.text += "\nEach fishing family needs a gozzo; each sea route, outpost camp and founding voyage needs a boat of its kind."
		if s.has("site"):
			body.text += "\nStill being built."
		elif wrights < town_boatyards(ytid).size():
			body.text += "\nNO BOATWRIGHT: every family has a job, so nothing is built. Set a house's function back to Home, or let a new family come."
		else:
			body.text += "\nBoatwright: a family from a plain home."
		var oq: Array = Boatyard.orders(yb)
		if oq.is_empty():
			body.text += "\nNothing on order."
		else:
			var ol := PackedStringArray()
			for od in oq:
				ol.append("%s (%d day%s of work left)" % [str(Boatyard.cfg.build[od.kind].name), int(od.left), "" if int(od.left) == 1 else "s"])
			body.text += "\nOn order: %s." % ", ".join(ol)
		if not Boatyard.on:
			body.text += "\nBoats free is on (Test tools): nobody needs a boat to work. The yard still builds what you order."
		if not s.has("site"):                                   # v1.279: why a boat cannot be ordered, in plain sight
			var ywhys := []
			for bk3 in Boatyard.cfg.build:
				var yw := Boatyard.cannot_order(yb, str(bk3), town_boatyards(ytid).size())
				if yw != "" and not ywhys.has(yw):
					ywhys.append(yw)
			if not ywhys.is_empty():
				body.text += "\nCANNOT ORDER: " + " ".join(ywhys)
	if str(s.kind) == "olive_press" and Play.on:              # S2
		var ptid := owner_town(s.at)
		var growers := 0
		for ph in plots.houses:
			if ph.kind != "annex" and int(ph.get("town", -1)) == ptid and str(ph.get("use", "home")) == "olive_grower":
				growers += maxi(1, int(ph.get("families", 1)))
		var presses := (Towns.book(ptid).get("kept", []) as Array).count("olive_press")
		var each_p := int(Trades.cfg.trades.olive_grower.press.each)
		body.text = "Presses the olive growers' olives into oil. One press serves %d grower families.\n%s has %d olive grower famil%s and %d finished press%s (room for %d)." % [each_p, str(Towns.book(ptid).name), growers, "y" if growers == 1 else "ies", presses, "" if presses == 1 else "es", presses * each_p]
		if growers == 0:
			body.text += "\nNo olive growers yet: give a house near the olive terraces the function \"An olive grower family\"."
		if not bool(Trades.cfg.get("press_on", true)):
			body.text += "\nThe press rule is switched off in Test tools: growers need no press."
	if Works.is_works(str(s.kind)) and Play.on:               # S1
		var wb := Towns.book(owner_town(s.at))
		var W: Dictionary = Works.cfg.works[str(s.kind)]
		var wl: Dictionary = wb.get("works_last", {}).get(str(s.kind), {})
		var have: Array = []
		for g in (W.takes.keys() + W.makes.keys()):
			have.append("%d %s" % [int(wb.stock.get(g, 0)), str(g).replace("_", " ")])
		body.text += "\nThe town holds %s. Yesterday its %ss made %s from %s." % [" and ".join(have), str(W.name),
			_goods_words(wl.get("made", {})) if not (wl.get("made", {}) as Dictionary).is_empty() else "nothing", _goods_words(wl.get("used", {})) if not (wl.get("used", {}) as Dictionary).is_empty() else "nothing"]
		if str(wl.get("why", "")) != "":
			body.text += "\n%d stood idle: %s." % [int(wl.idle), str(wl.why)]
		if W.has("takes_spare"):
			body.text += "\nEach day it takes %s of the catch before it goes to the stalls (one share from each fishing family) and salts it with %s.\nSalted fish keeps: it stays in the town's stock until sold at its stall or to the trading ship." % [_goods_words(W.takes_spare), _goods_words(W.takes)]
			if int(wb.stock.get("salt", 0)) < int(W.takes.get("salt", 0)):
				body.text += "\nSalt comes by the trading ship: ask for it at the trade post."
		if W.takes.has("grain") and int(wb.stock.get("grain", 0)) < int(W.takes.grain):
			body.text += "\nGrain comes by the trading ship: build a trade post at the dock and ask for grain there."
		if not Works.on:
			body.text += "\nMills and works are switched off in Test tools: it does nothing."
	if str(s.kind) == "pottery_stall" and Play.on:            # M3
		var tc := town_clay(owner_town(s.at))
		if not tc.is_empty():
			body.text += "\nIts pots are made of clay from the %s." % str(tc.name).to_lower()
	if str(s.kind) == Cisterns.KIND:                           # W2: who draws from it, and how many more it can take
		body.text = cistern_lines(s)
	if Carrying.is_stable(str(s.kind)):                        # C1; M1: each kind of stable has its own number of mules
		var sm := Carrying.stable_mules(str(s.kind))
		body.text = "%s here. %s goods to the stores, stalls and building sites of %s before any porter has to." % ["1 mule lives" if sm == 1 else "%d mules live" % sm, "It carries" if sm == 1 else "They carry", str(Towns.book(int(s.get("town", 0))).name)]
		body.text += "
" + Carrying.words(carry_tally(int(s.get("town", 0))))
		if bool(Carrying.cfg.get("locks", true)) and Play.on:
			body.text += "\n" + mule_lock_lines(int(s.get("town", 0)))
	if s.kind == "cart_shed":                                  # C2
		body.text = "%d cart is kept here. It carries the most of all, before any mule or porter, but only along lanes with no steps: a lane steeper than %d cm a metre is built as steps. A cart road (the Cart road tool) never has steps." % [int(Carrying.cfg.carts_per_shed), roundi(float(Carrying.cfg.cart_grade) * 100.0)]
		body.text += "\n" + Carrying.words(carry_tally(int(s.get("town", 0))))
	var store_links := []
	var store_mine := {}
	if Trades.cfg.get("stores", {}).has(s.kind):                # a store house (A2): what it holds and which stalls it supplies
		body.text = "Producers in reach carry their goods here, and it passes them to the stalls you choose below."
		var mine := {}
		for st in trade.get("stores", []):
			if int(st.service) == services.find(s):
				mine = st
		if mine.is_empty():
			body.text += "\nNothing has come in yet."
		else:
			var held := PackedStringArray()
			for g in mine.stock:
				held.append("%s for %d families (%d passed on)" % [g, int(mine.stock[g]), int(mine.passed.get(g, 0))])
			body.text += "\nBrought by %d producer famil%s: %s" % [int(mine.carriers), "y" if int(mine.carriers) == 1 else "ies", ", ".join(held) if not held.is_empty() else "nothing yet"]
			store_links = mine.links
			store_mine = mine
		body.text += "\nStone in the town's stock: %d" % int(Trades.stock.get("stone", 0))
		if store_links.is_empty():
			body.text += "\nNo stall is within its reach."
	if Calm.on() and str(s.kind) in ["dock", "pier", "breakwall"] and not s.has("site"):   # W1
		var cq: Vector2 = s.at
		if str(s.kind) != "breakwall":
			var CL := Piers.line_of(s, dock_length() - Piers.head())
			cq = (CL.at as Vector2) + (CL.dir as Vector2) * (float(CL.len) + float(harbour_cfg().berths.off))
		body.text += "\n" + Calm.words(calm_at(cq))
	var trips := track_trip_words(s.at, str(sc.name))
	if not trips.is_empty():                                   # live goods L1: how quick each trip of the tracked good is, in words
		body.text += "\n" + "\n".join(trips)
	picker_box.add_child(body)
	for l in store_links:                                      # one switch per stall in reach
		var sv: Dictionary = services[trade.stalls[l.stall].service]
		var lb := GameUI.style_button(_button(picker_box, "", "Press to switch this stall's supply from this store on or off.", func():
			var off: Array = s.get("off", [])
			if off.has(sv.at):
				off.erase(sv.at)
			else:
				off.append(sv.at)
			s["off"] = off
			_live_sig = ""                                       # RC4: at once
			_save_services()
			refresh(false)
			_fill_service_popup(s)), bool(l.on))
		lb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		lb.text = " %s  %s, %d m by lane: %s " % ["»" if l.on else " ", str(Households.cfg.services[sv.kind].name).capitalize(), int(round(float(l.effort))), store_link_words(store_mine, l)]
		lb.name = "Supply_%d" % int(l.stall)
	if s.has("site") and bool(s.site.get("boat", false)) and not boat_load.is_empty():   # J3: another boat for this site
		var sb := GameUI.style_button(_button(picker_box, " Send the loaded %s here " % str(Voyages.cfg.boats[boat_load.boat].name), "The boat waiting at the dock sails to this site.", func():
			var swhy := send_boat(s.at)
			if swhy != "" and game_ui:
				game_ui.toast(swhy)
			_fill_service_popup(s)))
		sb.name = "SendBoat"
	var is_dock: bool = (s.kind == "dock" or (s.kind in ["pier", "quay"] and _dock_of(int(s.get("town", 0))) == s)) and Play.on and not s.has("site")
	if is_dock:                                                # K3: one panel, three pages
		var tabs := HBoxContainer.new()
		picker_box.add_child(tabs)
		for tb in [["boats", " Boats "], ["routes", " Routes "], ["found", " New town "]]:
			GameUI.style_button(_button(tabs, str(tb[1]), "Show this page of the dock's panel.", func():
				dock_tab = str(tb[0])
				_fill_service_popup(s)), dock_tab == str(tb[0])).name = "DockTab_" + str(tb[0])
	if is_dock and dock_tab == "boats":
		Routes.ready()
		Voyages.ready()
		Outposts.ready()
		var bl := GameUI.style_label(Label.new(), "text")
		bl.text = town_boat_lines(int(s.get("town", 0)))
		bl.name = "DockBoats"
		picker_box.add_child(bl)
		var etid := int(s.get("town", 0))
		for t in Chart.trips:                                      # X3: boats away exploring, and more to send
			if int(t.from) == etid:
				var el := GameUI.style_label(Label.new(), "quiet")
				el.text = "A %s is away charting %s: %s." % [str(t.boat), str(Island.isles[Island.index_of(str(t.isle))].cfg.get("name", t.isle)), ("%d day%s to get there" % [int(t.out), "" if int(t.out) == 1 else "s"]) if int(t.out) > 0 else ("home in %d day%s" % [int(t.back), "" if int(t.back) == 1 else "s"])]
				picker_box.add_child(el)
		for isle in uncharted():
			var ename := str(Island.isles[Island.index_of(isle)].cfg.get("name", isle))
			var eboat := "gozzo"
			for k in Chart.cfg.boats:
				if not Boatyard.on or int(boat_book(etid).get("boats", {}).get(k, 0)) > 0:
					eboat = str(k)
					break
			var ewhy := Chart.cannot(isle, eboat, -1 if not Boatyard.on else int(boat_book(etid).get("boats", {}).get(eboat, 0)), int(Towns.book(etid).purse), true)
			var eb := GameUI.style_button(_button(picker_box, " Explore %s: send a %s (%d coin) " % [ename, eboat, int(Chart.cfg.provisions)], "X3: the boat sails to %s and back. Until a boat gets there the island is an old chart: nothing marked, no well or camp can be placed. The town has one %s fewer while it is away." % [ename, eboat] + ("" if ewhy == "" else " Cannot: " + ewhy), func():
				var w := explore(etid, isle, eboat)
				if w != "" and game_ui:
					game_ui.toast(w)
				refresh(false)
				_fill_service_popup(s)))
			eb.name = "Explore_" + isle
			eb.alignment = HORIZONTAL_ALIGNMENT_LEFT
			eb.disabled = ewhy != ""
	if is_dock and dock_tab == "found":
		if bool(Founding.cfg().on) and bool(Towns.book(int(s.get("town", 0))).founded):
			_boat_panel(s)                                        # J3: found a town by boat
		else:
			var fl := GameUI.style_label(Label.new(), "quiet")
			fl.text = "Founding towns is switched off." if not bool(Founding.cfg().on) else "This town is not yet founded itself."
			picker_box.add_child(fl)
	if s.has("outpost") and Play.on:                           # J5: the boat and the workers
		var o2: Dictionary = s.outpost
		var B2: Dictionary = Outposts.cfg.boats[o2.boat]
		var kb := GameUI.style_button(_button(picker_box, " Boat: %s (ferries %d families, brings home %d) " % [str(B2.name), int(B2.crew), RealCarry.hold_for(int(B2.hold), str(Outposts.cfg.kinds[o2.kind].good))], "Press for the next kind of boat.", func():
			Outposts.next_boat(o2)
			_outpost_ab.clear()
			_save_services()
			_fill_service_popup(s)))
		kb.name = "OutpostBoat"
		kb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var wrow := HBoxContainer.new()
		picker_box.add_child(wrow)
		for by in [-1, 1]:
			GameUI.style_button(_button(wrow, " − " if by < 0 else " + ", "Fewer workers." if by < 0 else "More workers.", func():
				Outposts.change_workers(o2, by)
				_save_services()
				_fill_service_popup(s))).name = "OutpostWorkers%s" % ("Less" if by < 0 else "More")
		var wl := GameUI.style_label(Label.new(), "text")
		wl.text = " Worker families: %d" % int(o2.workers)
		wrow.add_child(wl)
	if str(s.kind) == "boatyard" and Play.on and not s.has("site"):   # S3: order a boat (v1.279: with Boats free on too)
		var ytid2 := int(s.get("town", 0))
		for bkind in Boatyard.cfg.build:
			var BB: Dictionary = Boatyard.cfg.build[bkind]
			var ywhy := Boatyard.cannot_order(boat_book(ytid2), str(bkind), town_boatyards(ytid2).size())
			var ob := GameUI.style_button(_button(picker_box, " Build a %s: %d wood, %d coin, %d days " % [str(BB.name), int(BB.wood), int(BB.coin), int(BB.days)], "Paid now from the town's stock and purse. " + ("" if ywhy == "" else "Cannot: " + ywhy), func():
				var said_o := order_boat(ytid2, str(bkind))
				if said_o != "" and game_ui:
					game_ui.toast(said_o)
				refresh(false)
				_fill_service_popup(s)))
			ob.alignment = HORIZONTAL_ALIGNMENT_LEFT
			ob.disabled = ywhy != ""
			ob.name = "BuildBoat_" + str(bkind)
	if s.kind == "dockhouse":                                  # raise it a level (B1)
		var lv := int(s.get("level", 1))
		var LV: Array = harbour_cfg().dockhouse.levels
		var said := GameUI.style_label(Label.new(), "text")
		said.text = "Level %d of %d." % [lv, LV.size()]
		if Haul.docks_on:                                          # X1: what the level does
			said.text += " Its crane loads and lands %d units a day at this town's dock without carriers%s." % [Haul.crane(lv), "" if _dock_of(int(s.get("town", 0))) != null else " (once the town has a dock)"]
		picker_box.add_child(said)
		if lv < LV.size():
			var c := int(LV[lv].coin)
			var st := int(LV[lv].stone)
			var can := (not Play.on) or (Coin.purse >= c and int(Trades.stock.get("stone", 0)) >= st)
			var ub := GameUI.style_button(_button(picker_box, " Raise to level %d (%d coin + %d stone) " % [lv + 1, c, st], "A bigger dockhouse with more cranes: at level %d they load and land %d units a day without carriers." % [lv + 1, Haul.crane(lv + 1)] if Haul.docks_on else "A bigger dockhouse with more cranes. Only the look changes (Docks matter is off).", func():
				raise_dockhouse(s)
				_fill_service_popup(s)))
			ub.name = "RaiseLevel"
			ub.disabled = not can
	if s.kind == "boatyard" and not s.has("site"):             # the free upgrade to the level 2 look (Z3)
		var bsaid := GameUI.style_label(Label.new(), "text")
		bsaid.text = "Level %d look." % (2 if int(s.get("level", 1)) >= 2 else 1)
		picker_box.add_child(bsaid)
		if int(s.get("level", 1)) < 2:
			var bb := GameUI.style_button(_button(picker_box, " Upgrade to level 2 (free) ", "A bigger workshop with a half-built tartana. Free, looks only (boats are built as before), and it cannot be undone.", func():
				raise_boatyard(s)
				_fill_service_popup(s)))
			bb.name = "RaiseBoatyard"
	if s.kind == "lighthouse":                                 # the free upgrade to 19.4 m
		var lsaid := GameUI.style_label(Label.new(), "text")
		lsaid.text = "%s m tall." % ("19.4" if int(s.get("level", 1)) >= 2 else "12")
		picker_box.add_child(lsaid)
		if int(s.get("level", 1)) < 2:
			var lb := GameUI.style_button(_button(picker_box, " Upgrade to 19.4 m (free) ", "Raise the tower to its full height. Free, and it cannot be lowered again.", func():
				raise_lighthouse(s)
				_fill_service_popup(s)))
			lb.name = "RaiseLighthouse"
	if is_dock and dock_tab == "routes" and not bool(Routes.cfg.on):
		var offl := GameUI.style_label(Label.new(), "quiet")
		offl.text = "Boat routes are switched off (Test tools)."
		picker_box.add_child(offl)
	if is_dock and dock_tab == "routes" and bool(Routes.cfg.on):   # J4, K3: this town's boat routes
		_routes_ui(picker_box, s)
	if Play.on and str(s.kind) == "trade_post" and not s.has("site"):   # J6: what to export, what to import
		var pbk := Towns.book(int(s.get("town", 0)))
		var post := TradePost.of(pbk)
		for g in TradePost.cfg.goods:
			var G: Dictionary = TradePost.cfg.goods[g]
			if G.has("sell"):
				var on: bool = post.export.has(g)
				var have := int(pbk.stock.get(g, 0)) if TradePost.stored(g) else int(post.waiting.get(g, 0))
				var eb := GameUI.style_button(_button(picker_box, " %s Export %s: %s coin each%s " % ["✓" if on else "  ", str(G.name), TradePost.price_words(float(G.sell)), (" (keeps %d in stock)" % int(TradePost.cfg.keep.get(g, 0))) if TradePost.stored(g) else ""], "Click to switch exporting of this good on or off. Day goods (fish, wine and the like) are what was left unsold each day; stored goods are sold down to what the town keeps.", func():
					TradePost.toggle_export(post, g)
					_fill_service_popup(s)), on)
				eb.alignment = HORIZONTAL_ALIGNMENT_LEFT
				eb.name = "Export_" + str(g)
		for g in TradePost.cfg.import_order:
			var G2: Dictionary = TradePost.cfg.goods[g]
			var row := HBoxContainer.new()
			picker_box.add_child(row)
			var il := GameUI.style_label(Label.new(), "text")
			il.text = " Import %s: %d a call, %d coin each  " % [str(G2.name), int(post.import.get(g, 0)), int(G2.buy)]
			il.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(il)
			var less := _button(row, " less ", "Ask for %d fewer each call." % int(TradePost.cfg.import_step), func():
				TradePost.change_import(post, g, -1)
				_fill_service_popup(s))
			less.name = "ImportLess_" + str(g)
			var more := _button(row, " more ", "Ask for %d more each call (at most %d). The ship brings them while the town's purse lasts." % [int(TradePost.cfg.import_step), int(TradePost.cfg.import_most)], func():
				TradePost.change_import(post, g, 1)
				_fill_service_popup(s))
			more.name = "ImportMore_" + str(g)
	if Play.on and Towns.is_well(str(s.kind)) and not s.has("site") and bool(Towns.cfg.town_levels.on):   # G8: spend a development point
		var tb := Towns.book(int(s.get("town", 0)))
		for pk in Towns.cfg.perks.list:
			var held: bool = (tb.get("perks", []) as Array).has(pk.id)
			if not held and int(tb.get("points", 0)) < 1:
				continue
			var short_perk: bool = picker_box.find_child("WellCard", true, false) != null   # issue 17: on the town card, the name only; the rest in the tooltip
			var pb := GameUI.style_button(_button(picker_box, (" %s %s " % ["✓" if held else "Take", str(pk.name)]) if short_perk else (" %s %s: %s " % ["✓" if held else "Take", str(pk.name), str(pk.text)]), ("%s: %s\n" % [str(pk.name), str(pk.text)] if short_perk else "") + "A perk costs one development point. A town earns a point with each new level.", func():
				take_perk(int(s.get("town", 0)), str(pk.id))
				_fill_service_popup(s)), held)
			pb.alignment = HORIZONTAL_ALIGNMENT_LEFT
			pb.disabled = held
			pb.name = "Perk_" + str(pk.id)
	if Play.on and Towns.is_well(str(s.kind)) and not s.has("site") and not ready_houses(int(s.get("town", 0))).is_empty():   # M6
		var rn := ready_houses(int(s.get("town", 0))).size()
		var ab := GameUI.style_button(_button(picker_box, " Upgrade every ready house (%d) " % rn, "Approve every house in this town that is ready to move up. Each family's bigger home is paid from the town's stock; houses the town cannot pay for stay ready.", func():
			var tid2 := int(s.get("town", 0))
			var done := approve_all_upgrades(tid2)
			if game_ui:
				game_ui.toast("%d house%s moved up.%s" % [done, "" if done == 1 else "s", (" " + str(upgrade_short[tid2])) if upgrade_short.has(tid2) else ""])
			_fill_service_popup(s)), true)
		ab.name = "UpgradeAll"
	if not piazza_model(s).is_empty():                        # P1: a fixed model: no raise, lower or enlarge
		body.text = (body.text + "\n" + str(piazza_model(s).card)).strip_edges()
		body.visible = true
	if Levelling.on and hill and Towns.is_well(str(s.kind)) and s.has("pad_y") and not s.has("site") and piazza_model(s).is_empty():   # L1: the piazza's height is the player's to choose
		var lh := level_heights(s.at)
		var lsp := Levelling.spread(lh)
		body.text += "\nThe piazza is levelled at %.1f m (the ground under it runs from %.1f to %.1f m)." % [float(s.pad_y), float(lsp.lo), float(lsp.hi)]
		body.text = body.text.strip_edges()
		body.visible = true
		for up in [true, false]:
			var ny := Levelling.clamp_y(lh, float(s.pad_y) + (1.0 if up else -1.0) * float(Levelling.cfg.nudge))
			var more := maxi(0, Levelling.cost(lh, ny) - Levelling.cost(lh, float(s.pad_y)))
			var nb2 := GameUI.style_button(_button(picker_box, " %s the piazza %.1f m (%s) " % ["Raise" if up else "Lower", float(Levelling.cfg.nudge), ("%d stone" % more) if more > 0 else "no stone"], "The piazza is rebuilt at the new height; the retaining wall and steps follow. More levelling takes more stone from the town's stock; less gives none back.", func():
				var nwhy := nudge_piazza(s, up)
				if nwhy != "" and game_ui:
					game_ui.toast(nwhy)
				_fill_service_popup(s)))
			nb2.name = "PiazzaUp" if up else "PiazzaDown"
	if Play.on and Market.on and Towns.is_piazzetta(str(s.kind)) and not s.has("site"):   # B2: a piazzetta is a market of its own, with its own list
		var zp := VBoxContainer.new()
		zp.name = "MarketPart"
		zp.add_theme_constant_override("separation", 6)
		picker_box.add_child(zp)
		HouseCard.market(self, int(s.get("town", 0)), zp, func():
			refresh(false)
			_fill_service_popup(s), Towns._rkey(s.at))
	if Play.on and Towns.is_well(str(s.kind)) and not s.has("site") and piazza_model(s).is_empty():   # L2: a bigger piazza
		var nxs := Towns.next_size(Towns.radius_at(s.at))
		if not nxs.is_empty():
			var gb := GameUI.style_button(_button(picker_box, " Enlarge the piazza to %d m² (%d stone, %d coin) " % [Towns.area_of(float(nxs.r)), int(nxs.stone), int(nxs.coin)], "The piazza grows by one size. It can only grow over open ground and plots with no house yet, so enlarge it before houses ring it. The higher town levels ask for a bigger piazza. On a slope the extra levelling takes more stone.", func():
				var gwhy := enlarge_piazza(s)
				if gwhy != "" and game_ui:
					game_ui.toast(gwhy)
				_fill_service_popup(s)))
			gb.name = "PiazzaGrow"
	if Trades.cfg.get("stores", {}).has(str(s.kind)) or str(s.kind) in ["cart_shed", "mule_stable", "small_mule_stable"]:   # v1.191: a busy store's "Brought by ..." line is long: wrap it, or the card runs off the screen (v1.195: the stable's and shed's carrying lines too)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size.x = 560
	if Play.on and lockable(str(s.kind)) and not s.has("site"):   # mules plan C1: lock a mule to this building
		mule_lock_row(picker_box, int(s.get("town", 0)), Carrying.key_service(s.at), func(): _fill_service_popup(s))
	if Play.on:
		GameUI.style_button(_button(picker_box, " Take it away (%s back) " % _back_words(s), "Removes this building; part of its cost comes back.", func():
			remove_service(s.at, s)
			close_picker()))
	GameUI.style_button(_button(picker_box, " Close  (Esc) ", "Close this.", close_picker))
	if picker_box.find_child("WellCard", true, false) != null:   # issue 17: the town card's needs list scrolls so it all fits
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size.x = 40
		for group in [["Perk_", 2], ["Piazza", 2]]:              # perks two to a row; raise and lower side by side
			var bs := picker_box.get_children().filter(func(c): return c is Button and str(c.name).begins_with(str(group[0])) and str(c.name) != "PiazzaGrow")
			if bs.size() < 2:
				continue
			var grid := GridContainer.new()
			grid.columns = int(group[1])
			grid.name = str(group[0]) + "Grid"
			picker_box.add_child(grid)
			picker_box.move_child(grid, (bs[0] as Node).get_index())
			for bt in bs:
				picker_box.remove_child(bt)
				grid.add_child(bt)
				(bt as Button).clip_text = true
				(bt as Button).size_flags_horizontal = Control.SIZE_EXPAND_FILL
				(bt as Button).custom_minimum_size.x = (float(GameUI.cfg.house_card.width) - 8.0) * 0.5
				(bt as Button).tooltip_text = (bt as Button).text.strip_edges() + "\n" + (bt as Button).tooltip_text

		var last := picker_box.get_children().filter(func(c): return c is Button)   # Take it away and Close side by side
		if last.size() >= 2 and (last[-1] as Button).text.contains("Close") and (last[-2] as Button).text.contains("Take it away"):
			var row := HBoxContainer.new()
			picker_box.add_child(row)
			for bt in [last[-2], last[-1]]:
				picker_box.remove_child(bt)
				row.add_child(bt)
				(bt as Button).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var wc: Node = picker_box.find_child("WellCard", true, false)   # the Piazza and perks tab: the levelling, the piazza's buttons, the perks
		var part := VBoxContainer.new()
		part.name = "PiazzaPart"
		part.add_theme_constant_override("separation", 8)
		for c in picker_box.get_children():
			if c == body and body.visible or str(c.name) in ["PiazzaGrid", "PiazzaUp", "PiazzaDown", "PiazzaGrow", "Perk_Grid"] or str(c.name).begins_with("Perk_"):
				if str(c.name) in ["Perk_Grid"] or str(c.name).begins_with("Perk_"):
					if part.find_child("PerksHead", false, false) == null:
						HouseCard._label(part, str(GameUI.cfg.house_card.well_words.get("perks_head", "Perks")), "heading").name = "PerksHead"
				picker_box.remove_child(c)
				part.add_child(c)
		var parts := [wc.get_node("TownPart")]                     # the tabs, in the order of well_words.tabs; a part that is not there has null
		parts.append(part if part.get_child_count() > 0 else null)
		var mpart: VBoxContainer = null
		if Market.on and Play.on and not s.has("site"):            # A1: the Market tab: the most each good may sell in a day
			mpart = VBoxContainer.new()
			mpart.name = "MarketPart"
			mpart.add_theme_constant_override("separation", 6)
			HouseCard.market(self, int(s.get("town", 0)), mpart, func():
				refresh(false)                                      # the town's day is worked out again with the new cap
				_fill_service_popup(s))
			wc.add_child(mpart)
		parts.append(mpart)
		var bpart: VBoxContainer = null
		if Play.on and not s.has("site") and bool(Routes.cfg.on) and Routes.beach_rule() and _dock_of(int(s.get("town", 0))) == null and Towns.ids().size() > 1:   # A3: a town with no dock sends by gozzo from its beach
			bpart = VBoxContainer.new()
			bpart.name = "BoatsPart"
			bpart.add_theme_constant_override("separation", 6)
			_routes_ui(bpart, s)
			wc.add_child(bpart)
		parts.append(bpart)
		if parts[well_tab if well_tab < parts.size() else 0] == null:
			well_tab = 0
		if part.get_child_count() > 0 or mpart != null or bpart != null:
			if part.get_child_count() > 0:
				wc.add_child(part)
			var tabs := HBoxContainer.new()
			tabs.name = "Tabs"
			wc.add_child(tabs)
			wc.move_child(tabs, wc.get_node("TownPart").get_index())
			var names: Array = GameUI.cfg.house_card.well_words.get("tabs", ["TOWN", "PIAZZA AND PERKS"])
			for i in names.size():
				if i >= parts.size() or parts[i] == null:
					continue
				var tb := _button(tabs, " %s " % str(names[i]), "", func():
					well_tab = i
					_fill_service_popup(s))
				tb.name = "Tab%d" % i
				tb.flat = true
				tb.add_theme_font_size_override("font_size", 13)
				tb.add_theme_color_override("font_color", GameUI.col("heading") if i == well_tab else GameUI.col("quiet"))
				if i == well_tab:
					var u := StyleBoxFlat.new()
					u.bg_color = Color(0, 0, 0, 0)
					u.border_color = HouseCard.colour("frame")
					u.border_width_bottom = 2
					u.content_margin_left = 8
					u.content_margin_right = 8
					for st in ["normal", "hover", "pressed"]:
						tb.add_theme_stylebox_override(st, u)
			for i in parts.size():
				if parts[i] != null:
					(parts[i] as Control).visible = well_tab == i
		HouseCard.fit(picker_box, get_viewport().get_visible_rect().size.y)
	picker.visible = true


## J4, K3: a town's boat routes and the "new route" picker, built into `parent`: on the dock's Routes page,
## and (A3) on the town card's Boats tab of a town with no dock, which sends by gozzo from its beach.
func _routes_ui(parent: Control, s: Dictionary) -> void:
	var from_t := int(s.get("town", 0))
	var names := town_names()
	for r in Routes.from_town(from_t):
		var rrow := HBoxContainer.new()
		parent.add_child(rrow)
		GameUI.style_button(_button(rrow, " ✕ ", "Take this route away.", func():
			Routes.remove(int(r.id))
			_fill_service_popup(s))).name = "Route_%d" % int(r.id)
		for by in [-1, 1]:
			GameUI.style_button(_button(rrow, " − " if by < 0 else " + ", "Sail more often (costs more a day)." if by < 0 else "Sail less often (costs less a day).", func():
				Routes.change_every(r, by)
				_fill_service_popup(s))).name = "RouteEvery%s_%d" % ["Less" if by < 0 else "More", int(r.id)]
		var rl := GameUI.style_label(Label.new(), "text")
		rl.text = " " + route_lines(r, names).replace("\n", "\n ")
		rrow.add_child(rl)
	var others: Array = Towns.ids().filter(func(t): return t != from_t and (docks_by_town().has(t) or Haul.on) and not Towns.book(t).has("site"))   # C3: a town with no dock can be reached too (the boat is beached there)
	if others.is_empty():
		var nl := GameUI.style_label(Label.new(), "quiet")
		nl.text = "Found a second town and give it a dock to send goods or coin between your towns."
		parent.add_child(nl)
	else:
		if not others.has(int(route_pick.to)):
			route_pick.to = others[0]
			route_pick.to_store = ""
		var nh := GameUI.style_label(Label.new(), "heading")
		nh.text = "A new route"
		parent.add_child(nh)
		var gk: Array = (Routes.cfg.goods as Dictionary).keys()
		var bk2: Array = (Routes.cfg.boats as Dictionary).keys()
		var beach_end := -1                                      # A3: no dock at either end: only a boat that can be beached is offered
		if Routes.beach_rule() and not bool(route_pick.land):
			beach_end = from_t if not docks_by_town().has(from_t) else (int(route_pick.to) if not docks_by_town().has(int(route_pick.to)) else -1)
		if beach_end >= 0:
			bk2 = bk2.filter(func(k): return Routes.beachable(str(k)))
			if not bk2.has(route_pick.boat) and not bk2.is_empty():
				route_pick.boat = bk2[0]
		var day_good: bool = not Routes.stored(str(route_pick.good)) and not Routes.is_coin(str(route_pick.good))
		var fs: Array = [""] + town_stores(from_t).map(func(x): return str(x.key))
		var ts: Array = [""] + town_stores(int(route_pick.to)).map(func(x): return str(x.key))
		if not day_good or not fs.has(str(route_pick.from_store)):
			route_pick.from_store = ""
		if not day_good or not ts.has(str(route_pick.to_store)):
			route_pick.to_store = ""
		var bdays := int(Routes.cfg.boats[route_pick.boat].days)
		route_pick.every = clampi(int(route_pick.every), bdays, int(Routes.cfg.every_most))
		var row2 := HBoxContainer.new()
		parent.add_child(row2)
		_button(row2, " Carry: %s › " % str(Routes.cfg.goods[route_pick.good].name), "What the new route carries. Click for the next good.", func():
			route_pick.good = gk[(gk.find(route_pick.good) + 1) % gk.size()]
			_fill_service_popup(s)).name = "RouteGood"
		_button(row2, " From: %s › " % store_name(from_t, str(route_pick.from_store), "the quay"), "Where the boat loads. The quay takes whatever the whole town left unsold; a store house sends only what that store has left. (Stone, wood and coin always come from the town's stock.)", func():
			route_pick.from_store = fs[(fs.find(str(route_pick.from_store)) + 1) % fs.size()]
			_fill_service_popup(s)).name = "RouteFrom"
		var row3 := HBoxContainer.new()
		parent.add_child(row3)
		_button(row3, " To: %s › " % str(names.get(int(route_pick.to), "?")), "Which of your towns receives it. Click for the next town.", func():
			route_pick.to = others[(others.find(int(route_pick.to)) + 1) % others.size()]
			route_pick.to_store = ""
			_fill_service_popup(s)).name = "RouteTo"
		_button(row3, " Into: %s › " % store_name(int(route_pick.to), str(route_pick.to_store), "its stalls" if day_good else "its stock"), "Where the load lands. A store house passes it on to the stalls it supplies.", func():
			route_pick.to_store = ts[(ts.find(str(route_pick.to_store)) + 1) % ts.size()]
			_fill_service_popup(s)).name = "RouteInto"
		var row4 := HBoxContainer.new()
		parent.add_child(row4)
		_button(row4, " Boat: %s (%d) › " % [str(Routes.cfg.boats[route_pick.boat].name), int(Routes.cfg.boats[route_pick.boat].hold)], "Which boat sails it; the number is how much it carries a trip. Click for the next boat.", func():
			route_pick.boat = bk2[(bk2.find(route_pick.boat) + 1) % bk2.size()]
			_fill_service_popup(s)).name = "RouteBoat"
		_button(row4, " Sails every %s › " % ("day" if int(route_pick.every) == 1 else "%d days" % int(route_pick.every)), "How often the boat sails. Less often costs less a day. Click for the next.", func():
			route_pick.every = int(route_pick.every) + 1 if int(route_pick.every) < int(Routes.cfg.every_most) else bdays
			_fill_service_popup(s)).name = "RouteEvery"
		if beach_end >= 0:
			var bl := GameUI.style_label(Label.new(), "quiet")
			bl.name = "RouteBeach"
			bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			bl.custom_minimum_size.x = 380.0
			bl.text = "%s. It loads and lands %d units a day, by porters." % [Routes.no_dock_words(beach_end, names), int(Haul.cfg.beach_most)]
			parent.add_child(bl)
		var l_eff := land_effort_between(from_t, int(route_pick.to))   # C3: the same load by land and by sea, and the choice
		if Haul.roads_on and not is_inf(l_eff):                  # carts plan D3: along the roads
			l_eff = float(land_way_between(from_t, int(route_pick.to), str(route_pick.from_store), str(route_pick.to_store)).effort)
		if is_inf(l_eff) or Routes.is_coin(str(route_pick.good)) or not Haul.on:
			route_pick.land = false
		var cmp := GameUI.style_label(Label.new(), "quiet")
		cmp.name = "RouteCompare"
		cmp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cmp.custom_minimum_size.x = 520.0 if parent == picker_box else 380.0   # the town card is narrower than the dock's panel
		cmp.text = route_compare(from_t, int(route_pick.to), str(route_pick.good), str(route_pick.boat))
		parent.add_child(cmp)
		if not is_inf(l_eff) and Haul.on and not Routes.is_coin(str(route_pick.good)):
			_button(parent, " Goes by: %s › " % (("land (%s, no boat)" % (land_who(from_t, int(route_pick.to), str(route_pick.good), str(route_pick.from_store), str(route_pick.to_store)) if Haul.roads_on else "porters and mules")) if bool(route_pick.land) else "sea"), "Choose how this route goes. By land needs no boat and costs nothing a day, but moves only what the town's carriers have left over.", func():
				route_pick.land = not bool(route_pick.land)
				_fill_service_popup(s)).name = "RouteBy"
		var ropts := {"every": int(route_pick.every), "names": names}
		if bool(route_pick.land):
			ropts["land"] = true
			ropts["land_effort"] = l_eff
		if str(route_pick.from_store) != "":
			ropts["from_store"] = str(route_pick.from_store)
		if str(route_pick.to_store) != "":
			ropts["to_store"] = str(route_pick.to_store)
		var why_r := Routes.cannot(from_t, int(route_pick.to), str(route_pick.good), str(route_pick.boat), docks_by_town(), ropts)
		if why_r == "" and not bool(route_pick.land):         # S3: the route needs a boat of the town's
			why_r = boat_free_why(from_t, str(route_pick.boat))
		var sb2 := _button(parent, " Set up this route " if why_r == "" else " Cannot: %s " % why_r, "Starts a boat route from this town. The sending town pays the boat each day.", func():
			Routes.add(from_t, int(route_pick.to), str(route_pick.good), str(route_pick.boat), docks_by_town(), ropts)
			_fill_service_popup(s))
		sb2.disabled = why_r != ""
		sb2.name = "RouteAdd"


## Issue 15: a store house's line for one stall: what arrived today, or why nothing did.
func store_link_words(st: Dictionary, l: Dictionary) -> String:
	var W: Dictionary = GameUI.cfg.get("store_words", {})
	var good := str(trade.stalls[l.stall].get("good", ""))
	var gname := str(Trades.cfg.goods.get(good, {}).get("name", good)) if Trades.cfg.goods.get(good, {}) is Dictionary else good
	if not bool(l.on):
		return str(W.get("off", "switched off (press to supply it)"))
	var key := "%s/%d" % [good, int(l.stall)]
	var got := int(st.get("gave", {}).get(key, 0))
	var waited := int(st.get("short", {}).get(key, 0))
	var t := ""
	if got > 0:
		t = str(W.get("got", "got %s for %d families today")) % [gname, got]
	elif int(st.get("stock", {}).get(good, 0)) <= 0:
		t = str(W.get("none_in", "nothing today: no %s came into this store")) % gname
	else:
		t = str(W.get("none", "nothing today"))
	if waited > 0:
		t += str(W.get("waited", "; %d more waited for a carrier")) % waited
	return t


## What the picker says about a house under its heading.
## Overnight 9: the house's facts other than its families and level (job, sea, stone, woods), for
## the house card's Families tab and the old pop-up text.
func house_facts(h: Dictionary) -> String:
	var homes: int = int(h.get("families", maxi(1, int(h.floors) - 1)))
	var id := house_id(h)
	var t := ""
	if trade.get("jobs", {}).has(id):
		t += "\nJob: %s" % trade.jobs[id]
	elif Play.on and Boatyard.on and boatwrights(int(h.get("town", 0))).has(Play.plot_id(h)):   # S3
		t += "\nJob: %s (one family works at the boatyard)" % str(Boatyard.cfg.job)
		if trade.get("boats", {}).has(id):
			t += " (%d boat%s at the shore)" % [int(trade.boats[id]), "" if int(trade.boats[id]) == 1 else "s"]
	else:
		t += "\nJob: none (a plain home can give a market seller)"
	if h.get("use", "home") == "home" and not is_inf(float(h.get("shore", INF))):
		t += "\nThe sea is %d m away." % int(round(float(h.shore)))
	if Origins.on and Play.on and Towns.on and land == "island":   # M1
		t += "\nBuilt of %s." % Origins.name_of(house_stone(h))
	var nr: Dictionary = h.get("near", {})
	if nr.has("woods") or nr.has("stone"):
		t += "\nWoods %d m away, stone %d m away." % [int(round(float(nr.get("woods", 0.0)))), int(round(float(nr.get("stone", 0.0))))]
	if h.get("use", "home") == "woodcutter":
		t += "\nIts wood warms %d families." % (Trades.supplies("woodcutter", nr) * homes)
	if h.get("use", "home") == "quarry":
		t += "\nIt cuts %d stone every rent day." % (int(Trades.cfg.trades.quarry.yield) * homes)
	return t.strip_edges()


## A live-goods place key ("stall:12", "store:9": the number is the building's place in `services`) in words.
func _live_place_words(key: String) -> String:
	var i := int(key.get_slice(":", 1)) if key.contains(":") else -1
	if i >= 0 and i < services.size() and key.get_slice(":", 1).is_valid_int():
		return str(services[i].kind).replace("_", " ")
	return key.get_slice(":", 0).replace("_", " ")


## House card run HC4: what the People and Function tabs show, as plain data. Only what the game holds: a line the
## game cannot fill is left out (listed in the handoff).
func card_tabs(h: Dictionary) -> Dictionary:
	var id := house_id(h)
	var tid := int(h.get("town", 0))
	var use := str(h.get("use", "home"))
	var W: Dictionary = GameUI.cfg.house_card.new.words
	var P: Dictionary = W.people_tab
	var Fw: Dictionary = W.function_tab
	var fams: Array = (fam_by_house.get(id, []) as Array).duplicate()
	fams.sort_custom(func(a, b): return int(a.floor) < int(b.floor))
	var level := int(households.house_level_of(id)) if Households.ladder() else int(hh.get("house_level", {}).get(id, 1))
	var wp := work_place(h)
	var eff := walk_effort(h.m, wp.at) if not wp.is_empty() else 0.0
	var job := str(trade.get("jobs", {}).get(id, ""))
	var LT: Dictionary = LiveFish.towns.get(tid, {}) if LiveFish.on() else {}
	var landing := {}
	for L in (LT.get("plan", {}) as Dictionary).get("landings", []):
		if str(L.house) == id:
			landing = L
	var shop_of := {}
	for S in (LT.get("plan", {}) as Dictionary).get("shoppers", []):
		shop_of[str(S.fam)] = S
	var people := []
	for fam in fams:
		var fk := "%s/%d" % [id, int(fam.floor)]
		var blk := {"head": str(P.family) % [int(fam.floor) + 1, int(fam.level)], "band": str(fam.band).replace("_", " "),
			"people": str(W.people) % [int(GameUI.cfg.house_card.new.people.adults), int(GameUI.cfg.house_card.new.people.children)], "lines": []}
		# person 1, the worker
		var one := ""
		if job == "":
			one = str(P.no_job)
		elif wp.is_empty():
			one = str(P.works_home) % job
		else:
			one = str(P.works_at) % [job, str(wp.name)]
		var one_walk := {} if wp.is_empty() or job == "" else {"effort": eff, "band": HouseFacts.walk_band(eff, -1.0)}
		var brought := ""
		if not landing.is_empty() and int(landing.get("n", 0)) > 0 and int(fam.floor) == int(fams[0].floor):
			brought = str(P.brought) % [int(landing.n), str(landing.get("good", "fish")).replace("_", " ")]
		blk.lines.append({"who": str(P.worker), "words": one, "walk": one_walk, "more": brought})
		# person 2, who shops and runs the home
		if not LT.is_empty():
			var two := ""
			var two_walk := {}
			var more := ""
			if shop_of.has(fk):
				var S: Dictionary = shop_of[fk]
				var stall := _live_place_words(str(S.get("stall", "")))
				if is_inf(float(S.eff)):
					two = str(P.shop_no_way) % stall
				else:
					two = str(P.shops_at) % stall
					two_walk = {"effort": float(S.eff), "band": HouseFacts.walk_band(float(S.eff), -1.0)}
				var n_l := LiveFish._larder_n(LT, fk)
				more = str(P.came_home) % n_l if (LT.get("shopped", {}) as Dictionary).has(fk) else str(P.not_yet)
			elif not landing.is_empty() and (landing.get("own", []) as Array).has(fk):
				two = str(P.own_catch)
			else:
				two = str(P.no_stall)
			blk.lines.append({"who": str(P.shopper), "words": two, "walk": two_walk, "more": more})
			var ate := str((LT.get("ate_food", {}) as Dictionary).get(fk, "")).replace("_", " ")
			if ate == "" and (LT.get("fed", {}) as Dictionary).has(fk):
				ate = str(Trades.cfg.trades.fishing.good)
			var per := int(NewTime.cfg.get("larder", 2)) if NewTime.on else int(LiveFish.cfg.get("larder", 1))
			blk["larder"] = {"places": per, "filled": LiveFish._larder_n(LT, fk), "ate": str(W.last_ate) % ate if ate != "" else str(W.last_ate_none)}
		var yes := PackedStringArray()
		var no := PackedStringArray()
		for need in fam.needs:
			(yes if bool(fam.needs[need].met) else no).append(str(need_words([need])[0]))
		blk["has"] = "" if yes.is_empty() else str(P.has) % ", ".join(yes)
		blk["lacks"] = "" if no.is_empty() else str(P.lacks) % ", ".join(no)
		people.append(blk)
	# --- the Function tab: what the house does now
	var fn := []
	fn.append({"label": str(Fw.now), "words": HouseFacts.cap(str(Uses.cfg.uses[use].now))})
	if not wp.is_empty():
		fn.append({"label": str(Fw.workplace), "words": HouseFacts.cap(str(wp.name)), "walk": {"effort": eff, "band": HouseFacts.walk_band(eff, -1.0)}})
	elif job != "":
		fn.append({"label": str(Fw.workplace), "words": str(Fw.at_home)})
	var fl: Dictionary = Trades.fleet_of(use, level, fams.size())
	if not fl.is_empty():
		var bw := PackedStringArray()
		for kind in ["gozzo", "tartana", "leudo"]:
			var nb := int(fl.gozzo_crews) if kind == "gozzo" else (int(fl.leudo_sail) if kind == "tartana" else 0)
			if nb > 0:
				bw.append("%d %s" % [nb, kind])
		if not bw.is_empty():
			var lie := str(Fw.lie) % str(wp.name) if not wp.is_empty() else ""
			fn.append({"label": str(Fw.boats), "words": ", ".join(bw) + lie})
	elif trade.get("boats", {}).has(id):
		fn.append({"label": str(Fw.boats), "words": str(int(trade.boats[id]))})
	if not landing.is_empty():
		fn.append({"label": str(Fw.made), "words": str(Fw.made_n) % [int(landing.get("n", 0)), str(landing.get("good", "fish")).replace("_", " ")]})
		var to := str(landing.get("to", ""))
		if to != "":
			var tw := HouseFacts.cap(_live_place_words(to))
			var te := float(landing.get("eff", INF))
			fn.append({"label": str(Fw.goes), "words": tw if not is_inf(te) else str(Fw.no_way) % tw, "walk": {} if is_inf(te) else {"effort": te, "band": HouseFacts.walk_band(te, -1.0)}})
	elif use == "woodcutter":
		fn.append({"label": str(Fw.made), "words": str(Fw.warms) % (Trades.supplies("woodcutter", h.get("near", {})) * maxi(1, fams.size()))})
	elif use == "quarry":
		fn.append({"label": str(Fw.made), "words": str(Fw.stone) % (int(Trades.cfg.trades.quarry.yield) * maxi(1, fams.size()))})
	return {"people": people, "function": fn, "facts": house_facts(h)}


## House card run HC1: the walking effort between two spots, along the lanes where they join them (as the tracking
## arrows measure it): metres plus climb.
func walk_effort(a: Vector2, b: Vector2) -> float:
	var p := track_way(a, b)
	var ys := PackedFloat32Array()
	for q in p:
		ys.append(maxf(0.0, height(q.x, q.y)))
	return Track.effort_of(p, ys)


## House card run HC1: where the people of this house work: {"name", "at"}, or {} when they work at home.
func work_place(h: Dictionary) -> Dictionary:
	var use := str(h.get("use", "home"))
	var id := house_id(h)
	var NW: Dictionary = GameUI.cfg.house_card.new.get("work_names", {})
	if live_parking.has(id):                                   # a fishing house with live fish: where its boat lies
		var pk: Dictionary = live_parking[id]
		var k := str(pk.get("kind", "anchor"))
		if not (k in ["anchor", "buoy"]) and pk.has("at"):
			return {"name": str(NW.get(k, k)), "at": pk.at}
	var T = Trades.cfg.trades.get(use, null)
	if not (T is Dictionary):
		return {}
	if T.has("shore_within"):                                  # a boat off the house: the walk to the shore
		var sp = shore_point(h.m)
		return {"name": str(NW.get("shore", "the shore")), "at": sp} if sp != null else {}
	if T.has("near"):                                          # a trade that works a resource: the nearest ground of it
		var best := {}
		var bd := INF
		for r in Island.resources(str(T.near)):
			var d: float = (r.at as Vector2).distance_to(h.m) - float(r.get("radius", 0.0)) * 0.5
			if d < bd:
				bd = d
				best = r
		if not best.is_empty():
			var at: Vector2 = best.at
			if Gather.has(str(T.get("good", ""))):
				at = Gather.spot(h.m, str(T.good), Island.resources())
			else:
				at = (best.at as Vector2) + ((h.m as Vector2) - (best.at as Vector2)).normalized() * float(best.get("radius", 0.0)) * 0.5
			return {"name": str(T.get("near_name", "the " + str(T.near))), "at": at}
	return {}


## House card run HC1: everything the new house card shows for this house (HouseFacts.build), from what the game holds.
func card_facts(h: Dictionary) -> Dictionary:
	var id := house_id(h)
	var tid := int(h.get("town", 0))
	var use := str(h.get("use", "home"))
	var fams: Array = fam_by_house.get(id, [])
	var level := int(hh.get("house_level", {}).get(id, 1))
	if Households.ladder():
		level = int(households.house_level_of(id))
	var top := Households.top_level()
	var top_words := ""
	if house_capped(id, level):
		top = level
		top_words = Cisterns.say("capped", {"n": Cisterns.level_most()})
		top_words = top_words.left(1).to_upper() + top_words.substr(1) + "."
	var trade_top: int = Trades.level_most(use)
	if trade_top > 0 and top > trade_top:
		top = trade_top
		if level >= top:
			top_words = str(Trades.cfg.trades[use].fleet.words.top) % level
	var NC: Dictionary = GameUI.cfg.house_card.new
	var inp := {"use_name": str(Uses.cfg.uses[use].now), "level": level, "top": top, "at_top_words": top_words, "new_time": NewTime.on,
		"fams": fams, "rent": Coin.cfg.rent, "people": NC.people, "stored": GameUI.cfg.house_card.market, "water_words": cistern_words(h)}
	var ctx := {}
	var names := {}
	var served := {}
	for fam in fams:
		for need in fam.needs:
			if not ctx.has(need):
				ctx[need] = need_context(need, h)
				names[need] = str(need_words([need])[0])
				served[need] = str(ctx[need].get("name", names[need]))
	inp["ctx"] = ctx
	inp["names"] = names
	inp["served"] = served
	# --- the larder (live fish): places, what is in it, the last meal
	var homes: int = maxi(1, fams.size())
	if LiveFish.on() and LiveFish.towns.has(tid):
		var LT: Dictionary = LiveFish.towns[tid]
		var filled := 0
		var ate := ""
		var spare := false
		var hungry := false
		for f in homes:
			var fk := "%s/%d" % [id, f]
			filled += LiveFish._larder_n(LT, fk)
			if NewTime.on:
				var g := str((LT.get("ate_food", {}) as Dictionary).get(fk, ""))
				if g != "" and not ate.contains(g.replace("_", " ")):
					ate += ("" if ate == "" else ", ") + g.replace("_", " ")
			elif (LT.get("fed", {}) as Dictionary).has(fk) and ate == "":
				ate = str(Trades.cfg.trades.fishing.good)
			spare = spare or (LT.get("spare", {}) as Dictionary).has(fk)
			hungry = hungry or (LT.get("hungry", {}) as Dictionary).has(fk)
		var per := int(NewTime.cfg.get("larder", 2)) if NewTime.on else int(LiveFish.cfg.get("larder", 1))
		inp["larder"] = {"places": per * homes, "filled": filled, "ate": ate, "spare_gone": NewTime.on and spare, "hungry": hungry}
	# --- the walks: to work, to the piazza, to the well
	var walks := []
	var wp := work_place(h)
	if not wp.is_empty():
		walks.append({"key": "work", "name": str(wp.name), "effort": walk_effort(h.m, wp.at), "limit": -1.0})
	else:
		walks.append({"key": "work", "name": str(NC.words.walk_home), "effort": 0.0, "limit": -1.0})
	if Towns.on:
		walks.append({"key": "piazza", "name": "", "effort": walk_effort(h.m, Towns.book(tid).at), "limit": -1.0})
	if not fams.is_empty() and (fams[0].needs as Dictionary).has("water"):
		var wn: Dictionary = fams[0].needs.water
		walks.append({"key": "well", "name": "", "effort": float(wn.get("effort", INF)), "limit": float(wn.get("reach", -1.0))})
	inp["walks"] = walks
	# --- what the next level adds, and whether the town has it now
	if level < top:
		var now: Array = Households.cfg.levels[str(level)].needs
		var nn := []
		var work: Dictionary = trade_by.get(tid, trade)
		for need in Households.cfg.levels[str(level + 1)].needs:
			if now.has(need):
				continue
			var c := need_context(need, h)
			var N: Dictionary = Households.cfg.needs.get(need, {})
			var state := "none_reach"
			if (GameUI.cfg.house_card.market as Array).has(need):
				state = "none_market"
				if N.has("kinds"):                                    # two (three) kinds of food: how many kinds the town's stalls sold today
					var kinds := 0
					for g in work.get("goods", {}):
						if Records.is_food(str(g)) and int(work.goods[g].get("sold", 0)) + int(work.goods[g].get("own", 0)) > 0:
							kinds += 1
					if kinds >= int(N.kinds):
						state = "in_reach"
				elif bool(c.get("supplied", false)) and bool(c.get("staffed", false)) and bool(c.get("exists", true)):
					state = "in_reach"
			else:
				var best := INF
				for s in services:
					if (N.get("from", []) as Array).has(str(s.kind)) and not s.has("site") and int(s.get("town", 0)) == tid:
						best = minf(best, walk_effort(h.m, s.at))
				if best <= float(N.get("reach", 0.0)) and (not N.has("town_level") or int(c.get("town_level", 1)) >= int(N.town_level)):
					state = "in_reach"
			nn.append({"need": need, "name": str(need_words([need])[0]), "state": state})
		inp["next_needs"] = nn
		# --- the cost, with what the town holds, and the boats
		var cost: Dictionary = Towns.trim(upgrade_cost_in(tid, level + 1), tid) if Towns.on else upgrade_cost_in(tid, level + 1)
		var coin := int((Households.cfg.get("ladder", {}).get("coin", {}) as Dictionary).get(str(level + 1), 0)) if Households.ladder() else 0
		var fc: Dictionary = fleet_cost(use, level + 1)
		if int(fc.get("wood", 0)) > 0:
			cost = cost.duplicate()
			cost["wood"] = int(cost.get("wood", 0)) + int(fc.wood)
		coin += int(fc.get("coin", 0))
		var b := Towns.book(tid)
		var costs := []
		if coin > 0:
			costs.append({"key": "coin", "name": "coin", "need": coin, "have": int(b.purse)})
		for g in cost:
			costs.append({"key": str(g), "name": str(g).replace("_", " "), "need": int(cost[g]), "have": int(b.stock.get(g, 0))})
		var U: Dictionary = Trades.fleet_upgrade(use, level + 1)
		if U.has("free"):                                        # a free boat of the town's is part of the price
			var spare_n: int = Boatyard.spare(boat_book(tid), str(U.free), boats_used(tid)) if Boatyard.on else 1
			costs.append({"key": "boat", "name": "free " + str(U.free), "need": 1, "have": maxi(0, spare_n)})
		inp["costs"] = costs
		inp["fleet"] = fleet_needs(tid, use, level + 1)
		inp["ready"] = Upgrades.ready.has(id)
		# --- what it gives
		var gives := {"families": Households.family_floors(level + 1) - Households.family_floors(level), "boats": {}, "goods": {}}
		var fa: Dictionary = Trades.fleet_of(use, level).get("boats", {})
		var fb: Dictionary = Trades.fleet_of(use, level + 1).get("boats", {})
		for k in fb:
			gives.boats[k] = int(fb[k]) - int(fa.get(k, 0))
		for k in fa:
			if not fb.has(k):
				gives.boats[k] = -int(fa[k])
		var T = Trades.cfg.trades.get(use, null)
		if T is Dictionary and T.has("good") and T.has("feeds"):
			gives.goods[str(T.good).replace("_", " ")] = int(T.feeds) * int(gives.families)
		var ea: Dictionary = Trades.fleet_of(use, level).get("extra", {})
		var eb: Dictionary = Trades.fleet_of(use, level + 1).get("extra", {})
		for g in eb:
			gives.goods[str(g).replace("_", " ")] = int(eb[g]) - int(ea.get(g, 0))
		inp["gives"] = gives
	# --- an upgrade under way
	if BuildingWorks.has(id):
		var w: Dictionary = BuildingWorks.list[id]
		var rows := []
		for g in w.get("need", {}):
			rows.append({"name": str(g).replace("_", " "), "came": int(w.get("came", {}).get(g, 0)), "need": int(w.need[g])})
		inp["works"] = {"rows": rows, "hours_left": BuildingWorks.hours_left(id), "words": BuildingWorks.words(id), "level": int(w.get("level", level + 1)), "supplied": BuildingWorks.supplied(id)}
	return HouseFacts.build(inp)


func house_lines(h: Dictionary) -> String:
	var homes: int = int(h.get("families", maxi(1, int(h.floors) - 1)))
	var fl := int(h.floors)
	if h.has("cottage"):                                      # v1.217: the model's own storeys
		fl = int(Cottages.cfg.models[str(h.cottage)].floors[clampi(int(h.get("level", 1)), 1, 2) - 1])
	var t := "%d floor%s, %d famil%s" % [fl, "" if fl == 1 else "s", homes, "y" if homes == 1 else "ies"]
	if not Play.on:
		return t
	var id := house_id(h)
	if h.has("cottage"):
		t += "\n" + Cottages.say("house")
	t += "\n" + house_facts(h)
	for fam in fam_by_house.get(id, []):
		var parts := PackedStringArray()
		for need in fam.needs:
			var n: Dictionary = fam.needs[need]
			var why := "" if n.met else Households.why_not(need, n, need_context(need, h))   # issue 10: why not, in plain words
			parts.append("%s %s%s%s" % [str(need_words([need])[0]), "yes" if n.met else "NO", (" (%s)" % n.from) if n.met and str(n.get("from", "")) != "" else (" (rainwater)" if n.met and str(n.get("by", "")) == Cisterns.KIND else ""), (": " + why) if why != "" else ""])
		t += "\nFamily %d, level %d, %s: %s" % [int(fam.floor) + 1, int(fam.level), (fam.band as String).replace("_", " "), ", ".join(parts)]
	var top_level := int(hh.get("house_level", {}).get(id, 1))   # G7: the house's level and what the next one takes
	t = "Level %d of %d house (%s)\n" % [top_level, Households.cfg.levels.size() - 1, str(Households.cfg.levels[str(top_level)].name).to_lower()] + t
	if house_capped(id, top_level):                            # W2
		t += "\nR" + Cisterns.say("capped", {"n": Cisterns.level_most()}).substr(1) + "."
	elif Households.trade_capped(str(h.get("use", "home")), top_level):   # F2
		t += "\n" + str(Trades.cfg.trades[str(h.get("use", "home"))].fleet.words.top) % top_level
	elif top_level < Households.top_level():
		var up := upgrade_cost_in(int(h.get("town", 0)), top_level + 1)
		var costs := PackedStringArray()
		for g in up:
			costs.append("%d %s" % [int(up[g]), g])
		if Upgrades.ready.has(id):                              # M6
			if Households.ladder():                                # overnight 1: one house, one payment
				t += "\nREADY TO UPGRADE to level %d: every family meets the needs of its own level. Click Upgrade below; the house takes %s from the town's stock, once. Every family moves up a level and a new family can move into the new floor." % [int(Upgrades.ready[id].level), " and ".join(costs)]
			else:
				t += "\nREADY TO UPGRADE to level %d: %d famil%s every need. Click Upgrade below; each family's bigger home takes %s from the town's stock." % [int(Upgrades.ready[id].level), int(Upgrades.ready[id].n), "y meets" if int(Upgrades.ready[id].n) == 1 else "ies meet", " and ".join(costs)]
		elif Upgrades.auto:
			t += "\nMoves up to level %d when every need above is met and the town has %s for the bigger home." % [top_level + 1, " and ".join(costs)]
		else:
			t += "\nCan be upgraded to level %d when every need above is met (you approve it; it takes %s)." % [top_level + 1, " and ".join(costs)]
		t += "\nLevel %d then asks for: %s." % [top_level + 1, ", ".join(PackedStringArray(need_words(Households.cfg.levels[str(top_level + 1)].needs)))]
	return t


## G7: the Wood hover panel.
func wood_stock_lines() -> String:
	var tid := Towns.active
	var hc := Play.home_cost(Play.families(tid))
	var t := "Wood%s\nIn stock: %d\nWoodcutter families bring it from the woods." % [(" of " + str(Towns.book().name)) if Towns.books.size() > 1 else "", int(Towns.book().stock.get("wood", 0))]
	if hc.is_empty():
		t += "\nThe first %d families bring their own stone and wood. After that every new home takes %s from the stock." % [int(Play.cfg.home_cost.free_families), _goods_words(Play.cfg.home_cost.goods)]
	else:
		t += "\nEvery new home takes %s from the stock." % _goods_words(hc)
	for l in range(2, Households.top_level() + 1):
		if true:
			t += "\nA home moving up to level %d takes %s." % [l, _goods_words(upgrade_cost_in(tid, l))]
	t += "\nFamilies without work carry the materials: with fewer than %d of them a house goes up more slowly, down to %d%% of the usual speed with none (now %d without work)." % [int(Play.cfg.home_cost.carriers_wanted), int(round(float(Play.cfg.home_cost.no_carrier_speed) * 100.0)), jobless_homes(tid).size()]
	if wood_lines() != "":
		t += "\n\n" + wood_lines()
	if upgrade_short.has(tid):
		t += "\n" + str(upgrade_short[tid])
	return t


func _goods_words(goods: Dictionary) -> String:
	var p := PackedStringArray()
	for g in goods:
		p.append("%d %s" % [int(goods[g]), str(g).replace("_", " ")])
	return " and ".join(p)


## Needs in plain words ("food2" -> "two kinds of food").
## Issue 9: for the production screen, the families of these towns who want the need a good (or
## a records key) meets, and how many of them had it today: {"wanted", "got", "need", "words"}.
func need_tally(tids: Array, key: String) -> Dictionary:
	Trades.ready()
	var need := ""
	if Trades.cfg.goods.has(key) and Trades.cfg.goods[key] is Dictionary:
		need = str(Trades.cfg.goods[key].get("need", ""))
	elif Households.cfg.needs.has(key):
		need = key
	if need == "":
		return {}
	var wanted := 0
	var got := 0
	for hid in fam_by_house:
		if not tids.has(int(house_town.get(hid, 0))):
			continue
		for fam in fam_by_house[hid]:
			if (fam.needs as Dictionary).has(need):
				wanted += 1
				got += 1 if bool(fam.needs[need].met) else 0
	return {"wanted": wanted, "got": got, "need": need, "words": str(need_words([need])[0])}


## Issue 10: what the house card needs to say why a need is not met (see Households.why_not).
func need_context(need: String, h: Dictionary) -> Dictionary:
	var N: Dictionary = Households.cfg.needs.get(need, {})
	var kinds: Array = N.get("from", [])
	var tid := int(h.get("town", 0))
	var names := PackedStringArray()
	for k in kinds:
		var nm := str(Households.cfg.services.get(k, {}).get("name", k))
		if not names.has(nm) and names.size() < 2:
			names.append(nm)
	var ctx := {"name": " or ".join(names) if not names.is_empty() else str(need_words([need])[0]), "exists": false, "straight": INF,
		"town_level": int(Towns.book(tid).get("level", 1)) if Towns.on else 1}
	for s in services:
		if kinds.has(str(s.kind)) and not s.has("site") and (not Play.on or int(s.get("town", 0)) == tid):
			ctx.exists = true
			ctx.straight = minf(float(ctx.straight), (s.at as Vector2).distance_to(h.m))
			ctx.name = str(Households.cfg.services.get(s.kind, {}).get("name", s.kind)) if float(ctx.straight) == (s.at as Vector2).distance_to(h.m) else ctx.name
	var work: Dictionary = trade_by.get(tid, trade)
	var stalls: Array = work.get("stalls", [])
	var mine := stalls.filter(func(st): return kinds.has(str(st.get("kind", ""))))
	if not mine.is_empty() and need != "market":
		ctx["supplied"] = true
		ctx["staffed"] = mine.any(func(st): return bool(st.get("staffed", false)) or str(st.get("seller", "")) != "")
		var left := 0
		for st in mine:
			left += maxi(0, int(st.get("stock", 0)) - int(st.get("sold", 0)))
		ctx["left"] = left
	elif need == "fuel" or need == "food":
		ctx["supplied"] = true
		ctx["left"] = 0
	return ctx


static func need_words(needs: Array) -> Array:
	var W := {"oil": "olive oil", "delicacy": "a delicacy (shellfish or salted fish)", "piazza": "a piazza with a fountain", "luxury": "an imported luxury", "cloth": "plain cloth", "food2": "two kinds of food", "food3": "three kinds of food", "faith": "a shrine", "chapel": "a chapel", "church": "a church", "osteria": "wine at the osteria"}
	return needs.map(func(n): return str(W.get(n, n)))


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


## The world box round everything drawn under a node (empty when nothing is).
func _drawn_box(n: Node) -> AABB:
	var out := AABB()
	var first := true
	var todo: Array = [n]
	while not todo.is_empty():
		var c: Node = todo.pop_back()
		todo.append_array(c.get_children())
		if c is VisualInstance3D and (c as Node3D).is_visible_in_tree() and not (c is Light3D):
			var b: AABB = (c as VisualInstance3D).global_transform * (c as VisualInstance3D).get_aabb()
			if first:
				out = b
				first = false
			else:
				out = out.merge(b)
	return out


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
		plan_near = isle_at((r.pts as Array)[0])               # F4: plan again only on the island the road is on
	drawing = []
	refresh(true, true)


## R2 (v1.174): the lane as it will really run through the clicked points `pts`: round every approved or
## built plot and every placed building in its way (rules: lane_route.gd). {"pts", "bad", "round"}.
var _route_lanes := []
var _route_shapes := []
var _route_obs = null                       # what a lane may not cross, worked out when first asked for after a change

static var round_on := true                 # off (flag --noround) = as before v1.174: a lane runs straight through

func route_round(pts: Array, closed := false) -> Dictionary:
	var _fr := Time.get_ticks_usec()
	var out := _cart_rule(_no_cliff(_no_paving(_route_round(pts, closed), closed), closed), closed)
	FreezeLog.part("lane route", _fr)
	return out


static var cliff_rule_off := false          # flag --nocliffrule: lanes may run over cliffs, as before v1.210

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
	if not hill or cliff_rule_off or not bool(C.get("on", false)) or (r.pts as Array).size() < 2:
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


## Carts plan D1 (v1.194): the Cart road tool. `cart_mode` = the Roads tool is drawing a cart road.
var cart_mode := false
var cart_shade: MeshInstance3D = null       # the green / amber / red shading of the ground, shown while the tool is picked
var _cart_shade_for := ""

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


## D1: the ground shaded by the hillside rule while the Cart road tool is picked: green where a cart road
## may run any way, amber where only across the slope, red where not at all. One flat-coloured square
## every `shade.cell` metres, laid a little over the ground; made when first wanted.
func _cart_shade_show() -> void:
	var want: bool = cart_mode and tool == "draw" and land == "island" and CartRoads.on
	if not want:
		if cart_shade:
			cart_shade.visible = false
		return
	var key := "%d|%s" % [Island.isles.size(), str(CartRoads.cfg.shade)]
	if cart_shade == null or _cart_shade_for != key:
		if cart_shade:
			cart_shade.queue_free()
		_cart_shade_for = key
		var Z: Dictionary = CartRoads.cfg.shade
		var cols := [Color(), Color(Z.green[0], Z.green[1], Z.green[2], Z.green[3]), Color(Z.amber[0], Z.amber[1], Z.amber[2], Z.amber[3]), Color(Z.red[0], Z.red[1], Z.red[2], Z.red[3])]
		var stride := maxi(1, int(Z.cell))
		var lift := float(Z.lift)
		var verts := PackedVector3Array()
		var colours := PackedColorArray()
		var drawn := {}                                          # island -> squares drawn green, amber, red (for the tests)
		for i in Island.isles.size():
			var M := CartRoads.map(i)
			drawn[str(Island.isles[i].name)] = [0, 0, 0]
			var m: int = M.n
			var cls: PackedByteArray = M.cls
			var half_c := float(stride) * float(Island.isles[i].cell) * 0.5
			for row in range(0, m, stride):
				for c in range(0, m, stride):
					var kind := int(cls[row * m + c])
					if kind == 0:
						continue
					var p := CartRoads.spot(i, row, c)
					var col: Color = cols[kind]
					drawn[str(Island.isles[i].name)][kind - 1] += 1
					var q := [Vector2(p.x - half_c, p.y - half_c), Vector2(p.x + half_c, p.y - half_c), Vector2(p.x + half_c, p.y + half_c), Vector2(p.x - half_c, p.y + half_c)]
					var v := []
					for qq in q:
						v.append(Vector3(qq.x, maxf(height(qq.x, qq.y), 0.0) + lift, qq.y))
					for t in [0, 1, 2, 0, 2, 3]:
						verts.append(v[t])
						colours.append(col)
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_COLOR] = colours
		var mesh := ArrayMesh.new()
		if not verts.is_empty():
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		cart_shade = MeshInstance3D.new()
		cart_shade.name = "CartShade"
		cart_shade.mesh = mesh
		cart_shade.material_override = mat
		cart_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cart_shade.set_meta("squares", verts.size() / 6)
		cart_shade.set_meta("drawn", drawn)
		add_child(cart_shade)
	cart_shade.visible = true


## R4 (v1.176, Adam: "it's just not needed"): no lane across a piazza's paving. A path may start or end at a
## piazza's edge; a stretch that runs over the paving further in than lane.paving.edge metres is added to
## the route's "bad" stretches (shown red, the path not kept) and "paving" is set. Lanes already there (an
## old save's) are not looked at.
static var block_paving := false             # R6 (v1.178): on (flag --blockpaving, or plots.json fill.block_paving) = as before: the inside of a block of lanes is paved and levelled
var _lane_looks := {}                        # R7: lane -> the surface look of each of its pieces, as last drawn
var _lane_mats := {}
static var paving_on := true                 # off (flag --pavinglanes) = as before v1.176

func _no_paving(r: Dictionary, closed: bool) -> Dictionary:
	var P: Dictionary = plots.cfg.lane.get("paving", {})
	if not Play.on or not paving_on or not bool(P.get("on", false)) or (r.pts as Array).size() < 2:
		return r
	var line := Plots.smooth(r.pts, closed, 0.5)
	for s in services:
		if not Towns.has_piazza(str(s.kind)) or s.has("site"):
			continue
		var inner := PackedVector2Array(Towns.piazza(s.at, -float(P.get("edge", 1.0))))
		if inner.size() < 3:
			continue
		for piece in Geometry2D.intersect_polyline_with_polygon(line, inner):
			var ln := 0.0
			for i in piece.size() - 1:
				ln += piece[i].distance_to(piece[i + 1])
			if ln >= float(P.get("least", 1.0)):
				(r.bad as Array).append([piece[0], piece[piece.size() - 1]])
				r["paving"] = true
	return r


## What to tell the player when a path cannot be finished.
func _route_why(r: Dictionary) -> String:
	if r.has("cart"):                                         # carts plan D1
		return str(r.cart)
	if bool(r.get("cliff", false)):                            # N2
		return str(plots.cfg.lane.get("cliff", {}).get("words", "A lane cannot climb a cliff (the red stretch)."))
	if bool(r.get("paving", false)):
		return "A lane cannot cross the piazza (the red stretch): its paving is already open ground to walk and carry across. End the path at the piazza's edge."
	return "No room to take the lane round what stands there (the red stretch). Undo the last point (Ctrl+Z) or click another way."


func _route_round(pts: Array, closed := false) -> Dictionary:
	var R: Dictionary = plots.cfg.lane.get("round", {})
	if not Play.on or not round_on or not bool(R.get("on", false)) or pts.size() < 2:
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
			shapes.append(service_shape(s))
		var lanes := []
		for ln in plots.lines:
			var thin := PackedVector2Array()
			for i in range(0, (ln.pts as PackedVector2Array).size(), 4):
				thin.append(ln.pts[i])
			if (ln.pts as PackedVector2Array).size() > 0 and thin[-1] != ln.pts[-1]:
				thin.append(ln.pts[-1])
			lanes.append(thin)
		_route_obs = LaneRoute.obstacles(shapes, plots.half_w + float(R.get("gap", 0.6)), lanes, plots.half_w + float(R.get("gap", 0.6)) + 0.1)
		_route_lanes = lanes
		_route_shapes = shapes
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
	wall_pts = []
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
	tool = t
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

func _button(parent: Control, text: String, tip: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "PlotUI"
	add_child(layer)
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -272
	panel.offset_right = -12
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.offset_top = 12
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.08, 0.08, 0.72)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", sb)
	layer.add_child(panel)
	old_panel = panel
	panel.anchor_bottom = 1.0                                # never taller than the screen: it scrolls (the v1.60 panel ran off a laptop screen)
	panel.offset_bottom = -12
	if Play.on:
		panel.offset_top = 56
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	Growth.ready()
	Play.ready()
	var head := Label.new()
	head.text = "Paths and plots"
	head_lbl = head
	box.add_child(head)
	more_box = VBoxContainer.new()                           # test tools: created here, added to the panel lower down
	colours_btn = _button(more_box, " Trade colours: on " if Play.colours else " Trade colours: off ", "v1.59, with the game rules on: a house's function sets its wall colour (fishing families red, plain homes pale lime or cream, each house its own shade). Off = the town's palette colours.", func():
		Play.colours = not Play.colours
		colours_btn.text = " Trade colours: on " if Play.colours else " Trade colours: off "
		refresh(false))
	var card_btn: Array = [null]                              # house card run: the new house card, or the card as v1.282
	card_btn[0] = _button(more_box, " New house card: %s " % ("on" if HouseCard.is_new() else "off"), "House card run (v1.285): the new, wider house card with the needs table. Off = the card exactly as v1.282. Flag --oldhousecard.", func():
		HouseCard.new_on = 0 if HouseCard.is_new() else 1
		(card_btn[0] as Button).text = " New house card: %s " % ("on" if HouseCard.is_new() else "off")
		_fill_picker())
	(card_btn[0] as Button).name = "NewCardSwitch"
	SeaLanes.ready()                                          # K2: the rule switches of the depth run sit in Test tools
	Routes.ready()
	routes_btn = _button(more_box, " Boat routes: %s " % ("on" if bool(Routes.cfg.on) else "off"), "J4: the player's boat routes between towns. Off = no route sails or costs anything.", func():
		Routes.cfg.on = not bool(Routes.cfg.on)
		routes_btn.text = " Boat routes: %s " % ("on" if bool(Routes.cfg.on) else "off"))
	sroutes_btn = _button(more_box, " Routes from store houses, at a set frequency: %s " % ("on" if bool(Routes.cfg.store_routes) else "off"), "K3: a route may load at one store house and land in another, and sails as often as the player set. Off = every route runs quay to stalls as often as its boat can, as before v1.97.", func():
		Routes.cfg.store_routes = not bool(Routes.cfg.store_routes)
		sroutes_btn.text = " Routes from store houses, at a set frequency: %s " % ("on" if bool(Routes.cfg.store_routes) else "off"))
	legs_btn = _button(more_box, " Stall legs reach the ground: %s " % ("on" if bool(Households.cfg.services.stall_legs.on) else "off"), "K5: on a sloping piazza a stall stands level and gets longer legs. Off = it stands at the ground under its middle, as before v1.99.", func():
		Households.cfg.services.stall_legs.on = not bool(Households.cfg.services.stall_legs.on)
		legs_btn.text = " Stall legs reach the ground: %s " % ("on" if bool(Households.cfg.services.stall_legs.on) else "off")
		services_changed())
	ft_btn = _button(more_box, " Frame time shown: off ", "K6: shows frames a second and milliseconds a frame in the bottom left corner, so you can see how the game runs on your machine", func():
		ft_btn.text = " Frame time shown: %s " % ("on" if show_frame_time() else "off"))
	layers_btn = _button(more_box, " Layers drawn: everything ", "v1.273: builds the picture up one layer at a time: the land, then the sea, terraces, plants, trees, roads, houses and so on, back to everything. With the frame time shown you can read what each one costs. Only the drawing changes; the town lives on.", func():
		if layer_test == null:
			layer_test = LayerTest.start(get_parent(), self)
		layers_btn.text = " Layers drawn: %s " % layer_test.more()
		if frame_label == null or not frame_label.visible:
			show_frame_time()
			ft_btn.text = " Frame time shown: on ")
	Origins.ready()
	lux_btn = _button(more_box, " Portoro for the fountain and church: %s " % ("on" if bool(Origins.cfg.luxury.on) else "off"), "X2: a town needs 3 pieces of Portoro in its stone to become a Borgo (they go into its fountain), and 3 of the grand church's stone must be Portoro. Portoro comes from its quarry spot on Palmaria. Off = neither asks for it, as before v1.127. Needs Stone origins on.", func():
		Origins.cfg.luxury.on = not bool(Origins.cfg.luxury.on)
		lux_btn.text = " Portoro for the fountain and church: %s " % ("on" if bool(Origins.cfg.luxury.on) else "off")
		refresh(false))
	water_btn = _button(more_box, " Water line: %s " % ("on" if WaterLine.on() else "off"), "W1: with this on (the game's rule), a house plot is suggested only where a family would have a well in reach. Off: plots anywhere, as before v1.207.", func():
		WaterLine.cfg.on = not bool(WaterLine.cfg.on)
		water_btn.text = " Water line: %s " % ("on" if WaterLine.on() else "off")
		refresh())
	var fz_btn := _button(more_box, " Freeze log: %s " % ("on" if FreezeLog.on else "off"), "Q1: with this on, every frame longer than a quarter of a second writes a line to a log file on this computer: when, what set it off, and what took the time. Nothing is sent anywhere. The button below opens the folder.", func(): pass)
	fz_btn.pressed.connect(func():                            # (connected here: a nameless function keeps the button as it was when the function was made)
		FreezeLog.on = not FreezeLog.on
		if FreezeLog.on:
			FreezeLog.start(main_version)
		fz_btn.text = " Freeze log: %s " % ("on" if FreezeLog.on else "off"))
	fz_btn.name = "FreezeLogSwitch"
	var fo := _button(more_box, " Open the freeze log folder ", "Q1: opens the folder the freeze logs are in, so a file can be sent. The newest file is the last one by name.", func():
		FreezeLog.flush()
		OS.shell_open(FreezeLog.folder_path()))
	fo.name = "FreezeLogFolder"
	cistern_btn = _button(more_box, " Cisterns: %s " % ("on" if Cisterns.on() else "off"), "W2: with this on (the game's rule), a cistern gives rainwater to the 8 nearest homes that no well reaches, and those homes stop at level 2. Off: a cistern feeds nobody, as before v1.208.", func():
		Cisterns.cfg.on = not bool(Cisterns.cfg.on)
		cistern_btn.text = " Cisterns: %s " % ("on" if Cisterns.on() else "off")
		refresh())
	live_btn = _button(more_box, " Live fish: %s " % ("on" if LiveFish.on() else "off"), "L2 (v1.223): with this on, fish is live: boats land it, people, mules and carts carry it in real loads, families walk it home to a small larder and eat from it; it spoils by the end of the day after it is landed. On is the game's rule. Off: fish is counted in one daily sum, as before.", func():
		LiveFish.cfg.on = not bool(LiveFish.cfg.on)
		live_btn.text = " Live fish: %s " % ("on" if LiveFish.on() else "off")
		refresh(false))
	suggest_btn = _button(more_box, " %s " % (str(Suggest.cfg.words.setting) if Suggest.asked() else str(Suggest.cfg.words.setting_every)), "P1 (v1.220): when asked (the game's rule), drawing a road suggests no plots; use Suggest plots with the plot tools to ask for one side of a stretch. Along every road = as before v1.220.", func():
		Suggest.mode = "every" if Suggest.asked() else "asked"
		suggest_btn.text = " %s " % (str(Suggest.cfg.words.setting) if Suggest.asked() else str(Suggest.cfg.words.setting_every))
		refresh(true))
	PlotDraw.ready()
	plotdraw_btn = _button(more_box, " %s " % PlotDraw.say("setting_on" if PlotDraw.on() else "setting_off"), "Plot drawing (D1 to D5): with this on, the plot tool 'Plots' draws plot zones by hand (click points round the ground, then the tick) and the game's planner fills them; Suggest plots is hidden and no plots appear by themselves. Off = the game as at v1.230. Approved and built houses stay either way; zones not yet approved are dropped when it is switched off.", func():
		zd_switch(not PlotDraw.on()))
	plotdraw_btn.name = "PlotDrawSwitch"
	var f2b := _button(more_box, " Draw only what changed: %s " % ("on" if f2_on else "off"), "Speed plan F2: after each change, each drawing step skips itself when what it is drawn from is the same as last time. Off = everything is drawn again every time, as before v1.239.", func(): pass)
	f2b.name = "RedrawSkipSwitch"
	f2b.pressed.connect(func():
		f2_on = not f2_on
		_f2_read = true
		_f2_keys = {}
		f2b.text = " Draw only what changed: %s " % ("on" if f2_on else "off"))
	cottage_btn = _button(more_box, " Cottages round cisterns: %s " % ("on" if Cottages.on() else "off"), "v1.217: with this on (the game's rule), country cottages come up by themselves round a cistern, near a lane, up to the 8 homes it feeds. Off: plots are suggested along the lane instead, as before; cottages already there stay.", func():
		Cottages.cfg.on = not bool(Cottages.cfg.on)
		cottage_btn.text = " Cottages round cisterns: %s " % ("on" if Cottages.on() else "off")
		_cot_sig = {}
		refresh())
	carry_btn = _button(more_box, " Carrying free: %s " % ("off" if Carrying.on else "on"), "C1: with this off (the game's rule), goods on land are carried by the makers' own hands, by families with no function (porters) and by mules from a mule stable, and what nobody carries waits. On = carrying is never short, as before v1.105", func():
		Carrying.on = not Carrying.on
		carry_btn.text = " Carrying free: %s " % ("off" if Carrying.on else "on")
		refresh(false))
	stone_btn = _button(more_box, " Stone origins: %s " % ("on" if Origins.on else "off"), "M1: stone remembers which quarry it came from (the island's rock, Portoro, slate), through stores, boats and building sites; buildings remember what they are made of. Off = all stone is plain stone and nothing is tracked", func():
		Origins.on = not Origins.on
		stone_btn.text = " Stone origins: %s " % ("on" if Origins.on else "off")
		repaint()
		services_changed())
	surf_btn = _button(more_box, " Lanes: %s " % ("as the houses rise" if not lanes_plain else "all cobbled"), "Follow-on C: a lane starts as beaten earth and is paved as the houses along it rise (earth, rough stone, paving, cobbles; the piazza's own looks). All cobbled = as before v1.152. Numbers in data/play.json lane_surface; flag --plainlanes", func():
		lanes_plain = not lanes_plain
		surf_btn.text = " Lanes: %s " % ("as the houses rise" if not lanes_plain else "all cobbled")
		_draw_lanes())
	shape_btn = _button(more_box, " Piazza shape: %s " % ("from the ground" if Towns.natural() else "round"), "Follow-on B: a well's piazza follows the ground (same area, levelled, a few straight edges, stretched along the slope and open to the downhill side) instead of a perfect circle. Round = as before v1.151. Numbers in data/towns.json natural_piazza; flag --roundpiazza", func():
		Towns.natural_off = not Towns.natural_off
		shape_btn.text = " Piazza shape: %s " % ("from the ground" if Towns.natural() else "round")
		refresh(true))
	look_btn = _button(more_box, " Local materials: %s " % ("on" if Origins.cfg.looks.on else "off"), "M2: a house's stonework and the base under it, and the stone parts of placed buildings, take the colour of the stone they were built of; a building put up while its town holds slate gets a slate roof. Off = every building looks as it did before v1.109. Changes looks only, no rules", func():
		Origins.looks = not bool(Origins.cfg.looks.on)
		look_btn.text = " Local materials: %s " % ("on" if Origins.cfg.looks.on else "off")
		_kit_copies.clear()
		repaint()
		services_changed())
	haul_btn = _button(more_box, " Boat loading free: %s " % ("off" if Haul.on else "on"), "C3: with this off (the game's rule), a boat's load is carried to and from the quay by each town's carriers, a boat with no dock is beached and loads a few units a day, and routes can go by land. On = boats load and land their whole hold, as before v1.107", func():
		Haul.on = not Haul.on
		haul_btn.text = " Boat loading free: %s " % ("off" if Haul.on else "on")
		refresh(false))
	wb_btn = _button(more_box, " Building over water: %s " % ("on" if WaterBuild.on else "off"), "X4: a store house, boat house, osteria or trade post may stand partly over shallow water (up to 3 m deep) with one side on the shore, on a stone footing that costs stone by depth. Off = they want dry ground, as before v1.129", func():
		WaterBuild.on = not WaterBuild.on
		wb_btn.text = " Building over water: %s " % ("on" if WaterBuild.on else "off"))
	chart_btn = _button(more_box, " Sea chart: %s " % ("on" if Chart.on else "off"), "X3: islands no boat has reached are an old chart (nothing marked, no well or camp can be placed) until a boat explores them from a dock. Off = every island is known, as before v1.128", func():
		Chart.on = not Chart.on
		chart_btn.text = " Sea chart: %s " % ("on" if Chart.on else "off")
		refresh(false))
	docks_btn = _button(more_box, " Docks matter: %s " % ("on" if Haul.docks_on else "off"), "X1: a dockhouse makes its town's dock load and land boats faster (more with each level), and stone and timber go by boat only between two docks. Off = a dockhouse is for looks and heavy goods land on a beach, as before v1.126", func():
		Haul.docks_on = not Haul.docks_on
		docks_btn.text = " Docks matter: %s " % ("on" if Haul.docks_on else "off")
		refresh(false))
	Routes.ready()
	gozzo_btn = _button(more_box, " Dockless towns by gozzo only: %s " % ("on" if bool(Routes.cfg.beach.on) else "off"), "A3: where either end of a boat route has no dock, the boat must be a gozzo (it is beached and porters load it); a town with no dock may also send by gozzo. Off = as before v1.185: any boat may be beached at the far end, and the sending town needs a dock", func():
		Routes.cfg.beach.on = not bool(Routes.cfg.beach.on)
		gozzo_btn.text = " Dockless towns by gozzo only: %s " % ("on" if bool(Routes.cfg.beach.on) else "off")
		refresh(false))
	Towns.ready()
	pz_btn = _button(more_box, " Piazzettas: %s " % ("on" if bool(Towns.cfg.piazzetta.on) else "off"), "B1: a small square you draw as a rectangle; it is levelled, walled and paved and plots line its edges. Off = no new piazzetta can be drawn (ones already built stay)", func():
		Towns.cfg.piazzetta.on = not bool(Towns.cfg.piazzetta.on)
		pz_btn.text = " Piazzettas: %s " % ("on" if bool(Towns.cfg.piazzetta.on) else "off"))
	pzs_btn = _button(more_box, " Markets on piazzettas: %s " % ("on" if bool(Towns.cfg.piazzetta.get("stalls", true)) else "off"), "B2: a stall may stand on a piazzetta, which is then a market of its own with its own selling caps. Off = stalls only on the main piazza; a stall already on a piazzetta counts with the main piazza", func():
		Towns.cfg.piazzetta["stalls"] = not bool(Towns.cfg.piazzetta.get("stalls", true))
		pzs_btn.text = " Markets on piazzettas: %s " % ("on" if bool(Towns.cfg.piazzetta.stalls) else "off")
		refresh(false))
	bk_btn = _button(more_box, " No paving behind houses: %s " % ("off" if Plots.back_paving else "on"), "A4: a lane drawn behind a house never paves the ground at its back wall; only fronts and sides are paved out to a lane. Off = as v1.179 to v1.187", func():
		Plots.back_paving = not Plots.back_paving
		bk_btn.text = " No paving behind houses: %s " % ("off" if Plots.back_paving else "on")
		refresh(true))
	pzt_btn = _button(more_box, " Piazzettas count for town level: %s " % ("on" if bool(Towns.cfg.piazza.get("total", true)) else "off"), "B3: a town level's piazza area is the total of the main piazza and the town's piazzettas. Off = the main piazza alone, as before v1.189", func():
		Towns.cfg.piazza["total"] = not bool(Towns.cfg.piazza.get("total", true))
		pzt_btn.text = " Piazzettas count for town level: %s " % ("on" if bool(Towns.cfg.piazza.total) else "off")
		refresh(false))
	sw_btn = _button(more_box, " Second wells (asked each time): %s " % ("on" if bool(Towns.cfg.second_well.on) else "off"), "B4: a well placed on a spring near a town brings the question: a new town, or a second well for that town. Off = never asked; a later well always founds a town", func():
		Towns.cfg.second_well.on = not bool(Towns.cfg.second_well.on)
		sw_btn.text = " Second wells (asked each time): %s " % ("on" if bool(Towns.cfg.second_well.on) else "off"))
	ml_btn = _button(more_box, " Mule locks: %s " % ("on" if bool(Carrying.cfg.get("locks", true)) else "off"), "Mules plan C1: a mule can be locked to one building from that building's card; it then carries only that building's goods. Off = every lock is ignored and all mules roam", func():
		Carrying.cfg["locks"] = not bool(Carrying.cfg.get("locks", true))
		ml_btn.text = " Mule locks: %s " % ("on" if bool(Carrying.cfg.locks) else "off")
		refresh(false))
	berth_btn = _button(more_box, " Berths and water depth: %s " % ("on" if berths_on else "off"), "Plan H2: a harbour has one berth for each stretch of free deck side, and a bigger boat needs deeper water at its berth. Off = any number of boats at any dock, as before v1.199", func():
		berths_on = not berths_on
		berth_btn.text = " Berths and water depth: %s " % ("on" if berths_on else "off")
		docks_by_town()
		_draw_preview())
	dockhouse_btn = _button(more_box, " Dockhouse on a pier: %s " % ("on" if dockhouse_fixed() else "off"), "Plan H3: the dockhouse is placed on a dock or pier and is where the harbour's boats come and go. Off = it is placed at the shore or on a dock's end, and boats use the dock's end, as before v1.200. Dockhouses already built stay", func():
		harbour_cfg().dockhouse.on_pier = not dockhouse_fixed()
		dockhouse_btn.text = " Dockhouse on a pier: %s " % ("on" if dockhouse_fixed() else "off")
		_ghost = {}
		_draw_preview())
	pier_btn = _button(more_box, " Pier tool: %s " % ("on" if Piers.on else "off"), "Plan H1: piers drawn like paths, from the Build menu's Harbour group. Off = the tool refuses to draw; piers already built stay", func():
		Piers.cfg.on = not Piers.on
		pier_btn.text = " Pier tool: %s " % ("on" if Piers.on else "off")
		pier_pts = []
		_draw_preview())
	cr_btn = _button(more_box, " Cart road tool: %s " % ("on" if CartRoads.on else "off"), "Carts plan D1: a second road tool that draws a cart road: no steps, refused where too steep for a cart, the ground shaded green / amber / red while it is picked. Off = the tool is not in the tool bar; cart roads already drawn stay", func():
		CartRoads.cfg.on = not CartRoads.on
		cr_btn.text = " Cart road tool: %s " % ("on" if CartRoads.on else "off")
		if not CartRoads.on:
			set_cart_mode(false)
		if game_ui:
			game_ui.update())
	lr_btn = _button(more_box, " Land routes use roads and carts: %s " % ("on" if Haul.roads_on else "off"), "Carts plan D3: a route by land follows the drawn lanes and cart roads, and goes by cart where a way with no steps joins the two ends. Off = as before v1.196: open ground only, mules and porters only.", func():
		Haul.roads_on = not Haul.roads_on
		lr_btn.text = " Land routes use roads and carts: %s " % ("on" if Haul.roads_on else "off")
		_land_ways = {})
	ch_btn = _button(more_box, " Cart changeover at store houses: %s " % ("on" if bool(Carrying.cfg.changeover.on) else "off"), "Carts plan D2: a cart takes a building site's materials on from a store house, so it counts for a site only where a way with no steps joins the two. Off = as before v1.195: the carts' spare work counts for every site, steps or not", func():
		Carrying.cfg.changeover.on = not bool(Carrying.cfg.changeover.on)
		ch_btn.text = " Cart changeover at store houses: %s " % ("on" if bool(Carrying.cfg.changeover.on) else "off")
		refresh(false))
	co_btn = _button(more_box, " Carrying order (food first): %s " % ("on" if Carrying.ordered() else "off"), "Mules plan C2: on a day with too little carrying, food for the stalls goes first, then building materials and building sites, then everything else. Off = as before v1.193: first come, first carried", func():
		Carrying.cfg.order.on = not Carrying.ordered()
		co_btn.text = " Carrying order (food first): %s " % ("on" if Carrying.ordered() else "off")
		refresh(false))
	Trades.ready()
	door_btn = _button(more_box, " Selling from the door: %s " % ("on" if bool(Trades.cfg.direct.on) else "off"), "A2: in a town at the lowest town level, families take a good straight from the house that makes it, with no stall. Off = a stall is always needed, as before v1.184", func():
		Trades.cfg.direct.on = not bool(Trades.cfg.direct.on)
		door_btn.text = " Selling from the door: %s " % ("on" if bool(Trades.cfg.direct.on) else "off")
		refresh(false))
	Market.ready()
	cap_btn = _button(more_box, " Market selling caps: %s " % ("on" if Market.on else "off"), "A1: a market sells no more of a good in a day than the cap set on the town card's Market tab; the rest stays for the boats. Off = every cap is ignored and the tab is hidden", func():
		Market.on = not Market.on
		cap_btn.text = " Market selling caps: %s " % ("on" if Market.on else "off")
		refresh(false))
	lim_btn = _button(more_box, " Production limits and reserves: %s " % ("on" if Limits.on else "off"), "P4: a town's limit on a stored good stops its makers adding to the stock above it; a reserve keeps workshops from using the last of an input. Set them on the Production screen. Off = every setting is ignored", func():
		Limits.on = not Limits.on
		lim_btn.text = " Production limits and reserves: %s " % ("on" if Limits.on else "off")
		refresh(false))
	rec_btn = _button(more_box, " Production records: %s " % ("on" if Records.on else "off"), "P1: every rent day each town writes down what it made, used and holds of each good, and why makers stood idle. Off = nothing is written (the production screen then stays empty)", func():
		Records.on = not Records.on
		rec_btn.text = " Production records: %s " % ("on" if Records.on else "off"))
	Cargo.ready()
	cargo_btn = _button(more_box, " Cargo on deck: %s " % ("on" if bool(Cargo.cfg.on) else "off"), "K4: founding, route and outpost boats and the trading ship show what they carry. For show only.", func():
		Cargo.cfg.on = not bool(Cargo.cfg.on)
		cargo_btn.text = " Cargo on deck: %s " % ("on" if bool(Cargo.cfg.on) else "off"))
	lanes_btn = _button(more_box, " Boats steer round land: %s " % ("on" if bool(SeaLanes.cfg.on) else "off"), "K2: founding, route and outpost boats and the trading ship follow a course over deep water round the islands. Off = straight lines, as before v1.96.", func():
		SeaLanes.cfg.on = not bool(SeaLanes.cfg.on)
		SeaLanes._paths = {}
		_outpost_ab = {}
		_courses_sig = ""
		lanes_btn.text = " Boats steer round land: %s " % ("on" if bool(SeaLanes.cfg.on) else "off"))
	courses_btn = _button(more_box, " Show boat courses: off ", "K2: draws a pale line on the water along the course of every route, founding and outpost boat.", func():
		show_courses = not show_courses
		courses_btn.text = " Show boat courses: %s " % ("on" if show_courses else "off"))
	show_courses = flag("--showlanes")
	play_btn = _button(box, " Game rules: on " if Play.on else " Game rules: off ", "v1.58, the first playable: with the game rules on, houses are built only on plots you approve, one family at a time as they arrive; how fast they come follows how well the families already there are served. Off = the test field as before (every plot built at once).", func(): set_play(not Play.on))
	_button(box, " New game ", "Start again: removes every lane and placed thing, and every family.", new_game)
	status = Label.new()                                    # what to do, and the counts: at the top, where it is always in view (v1.57)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(236, 0)
	status.add_theme_font_size_override("font_size", 13)
	box.add_child(status)
	boxes_btn = _button(box, " Boxes view: off  (B) ", "v1.57: every building as a low flat box in the colour of its function (see the list under the buttons), placed things as boxes too. Nothing gets in the way of the mouse, so choosing and placing are easiest here. Press again (or B) for the houses.", func():
		set_view("houses" if view == "boxes" else "boxes"))
	draw_btn = _button(box, " » Draw paths ", "Click on the ground to add points; the lane curves gently through them", func(): set_tool("draw"))
	_button(box, " Finish path  (Enter) ", "End the path at its last point. A double-click or a right-click does the same.", finish_path)
	_button(box, " Undo last point  (Backspace) ", "Take back the last point of the path being drawn", undo_point)
	delete_btn = _button(box, " Delete a path ", "Then click a lane to remove it. The blocks beside it are planned again.", func(): set_tool("delete"))
	approve_btn = _button(box, " Approve plots (brush) ", "The game: then hold the left mouse button and drag over the outlined plots beside your lanes. Approved plots turn green; a family will build on each as they arrive. Hold Shift (or press 'Brush') to take approval back from a plot nobody lives on yet.", func(): set_tool("approve"))
	brush_btn = _button(box, " Brush: approves ", "What the brush does: approve plots, or take approval back", func():
		brush_add = not brush_add
		brush_btn.text = " Brush: approves " if brush_add else " Brush: takes back "
		_draw_preview())
	approve_btn.visible = Play.on
	brush_btn.visible = Play.on
	use_btn = _button(box, " Choose a function ", "Then click a house: a list opens (bottom right of the view) showing what the house is now and what else it can be. Click a line to choose. Your choices win over the automatic ones and stay with the house. Easiest in the boxes view.", func(): set_tool("use"))
	forget_btn = _button(box, " Forget my uses ", "Drop every use you chose by hand; all uses are automatic again", func():
		Uses.choices = []
		note = ""
		refresh())
	clear_btn = _button(box, " Clear everything ", "Remove every path", func():
		drawing = []
		plots.clear()
		refresh())
	view_btn = _button(box, " Showing: houses ", "Switch between the kit houses, flat plots coloured by how they were laid out, and flat plots coloured by use", func():
		set_view({"houses": "plots", "boxes": "plots", "plots": "uses", "uses": "houses"}[view]))
	palette_btn = _button(box, " Colours: %s " % Palette.cur().name, "v1.37: the town's colour palette. Steps through the palettes in data/palettes.json: house walls, shutters and trim, roofs, paving, sea and haze change together. The layout is not touched.", func():
		Palette.next()
		palette_btn.text = " Colours: %s " % Palette.cur().name
		palette_btn.tooltip_text = str(Palette.cur().note)
		repaint())
	Households.ready()
	hh_btn = _button(box, " Households: on " if Households.on else " Households: off ", "v1.54: with households on, each house looks as well off as its families are (worn or fresh plaster, shutters, plants), by how many of their needs are in reach; families with every need met move up a level. With Growth on too, new families only come while needs are being met, and a house gets a second family floor only at level 2. Off = wealth is random, as before.", func():
		Households.on = not Households.on
		hh_btn.text = " Households: on " if Households.on else " Households: off "
		refresh())
	place_btn = _button(box, " Place: %s " % place_text(), "v1.53: then click the ground to put one down. Click this button again to change what is placed: fountain (water), shrine (faith), market stall (food), wood store (fuel). A fountain can only go on a spring (the blue rings). 'Delete a path' also removes a placed thing.", func():
		var order: Array = service_order()
		if not order.has(place_kind):
			place_kind = order[0]
		elif tool == "place":
			place_kind = order[(order.find(place_kind) + 1) % order.size()]
		set_tool("place"))
	reach_btn = _button(box, " Reach: %s " % reach_view, "v1.53: shows over each house which needs have a service in reach of its door, walking along the lanes (climbing counts extra): blue water, orange food, brown fuel, white faith. Small red markers are out of reach.", func():
		var order: Array = ["off", "all"] + Array(Households.cfg.view.needs)
		reach_view = order[(order.find(reach_view) + 1) % order.size()]
		reach_btn.text = " Reach: %s " % reach_view
		_draw_reach()
		_status())
	anywhere_btn = _button(box, " Fountains: anywhere " if fountains_anywhere else " Fountains: on springs ", "The framework's setting: by default a fountain or well can only be built on a spring. Anywhere lifts the rule.", func():
		fountains_anywhere = not fountains_anywhere
		anywhere_btn.text = " Fountains: anywhere " if fountains_anywhere else " Fountains: on springs ")
	var look_text := func() -> String:
		return " Well look: by families " if Towns.look == 0 else " Well look: %d of 5 " % Towns.look
	up_btn = _button(more_box, " Upgrades automatic: %s " % ("on" if Upgrades.auto else "off"), "M6: off (the game's rule) = a house that meets its needs is only marked ready; it moves up when you click Upgrade in its pop-up, or 'Upgrade every ready house' at the well. On = ready families move up by themselves, as before v1.113", func():
		Upgrades.auto = not Upgrades.auto
		up_btn.text = " Upgrades automatic: %s " % ("on" if Upgrades.auto else "off")
		refresh(false))
	wl_btn = _button(more_box, " Wealth shown on houses: %s " % ("on" if bool(Households.cfg.shows.get("wealth_on", true)) else "off"), "M5: a plastered house shows how its families fare: poor (under 30% of needs met) has worn, stained plaster, faded plank shutters and plain openings; middle (30 to 79%) louvred shutters and a plinth; rich (80% and over) fresh paint, pediments, corner stones and flowers. Off = every house is drawn as middle. Looks only", func():
		Households.cfg.shows["wealth_on"] = not bool(Households.cfg.shows.get("wealth_on", true))
		wl_btn.text = " Wealth shown on houses: %s " % ("on" if bool(Households.cfg.shows.wealth_on) else "off")
		refresh(false))
	lime_btn = _button(more_box, " Lime: %s " % ("on" if Lime.on else "off"), "M4: a home moving up to level 2 needs lime for its plaster, made in a lime kiln from stone and wood; level 1 houses are bare stone (with Local materials on). Off = no home needs lime, kilns stand idle, every house is plastered", func():
		Lime.on = not Lime.on
		lime_btn.text = " Lime: %s " % ("on" if Lime.on else "off")
		repaint()
		refresh(false))
	smoke_btn = _button(more_box, " Kiln smoke: %s " % ("on" if KilnSmoke.on() else "off"), "Smoke from the lime kiln's chimney and a glow in its mouth, only on days the kiln burned lime (data/smoke.json). Off = no smoke or glow. Looks only", func():
		KilnSmoke.ready()
		KilnSmoke.cfg["on"] = not bool(KilnSmoke.cfg.get("on", true))
		smoke_btn.text = " Kiln smoke: %s " % ("on" if KilnSmoke.on() else "off")
		services_changed())
	works_btn = _button(more_box, " Mills and works: %s " % ("on" if Works.on else "off"), "S1: a mill grinds imported grain into flour for the bakers each rent day. Off = mills stand idle (bakers then have no flour unless it is bought ready ground)", func():
		Works.on = not Works.on
		works_btn.text = " Mills and works: %s " % ("on" if Works.on else "off")
		refresh(false))
	press_btn = _button(more_box, " Olive press needed: %s " % ("on" if bool(Trades.cfg.get("press_on", true)) else "off"), "S2: olive grower families make oil only if their town has an olive press (one press serves three families). Off = growers need no press", func():
		Trades.cfg["press_on"] = not bool(Trades.cfg.get("press_on", true))
		press_btn.text = " Olive press needed: %s " % ("on" if bool(Trades.cfg.press_on) else "off")
		refresh(false))
	boats_btn = _button(more_box, " Boats free: %s " % ("off" if Boatyard.on else "on"), "S3: off = boats are built at a boatyard and belong to their town: each fishing family needs a gozzo, each sea route, camp and founding voyage a boat of its kind. On = boats cost nothing and are never short, as before", func():
		Boatyard.on = not Boatyard.on
		boats_btn.text = " Boats free: %s " % ("off" if Boatyard.on else "on")
		refresh(false))
	isl_btn = _button(more_box, " Other islands dressed: %s " % ("on" if Island.dress_others else "off"), "V3: Giannutri and Palmaria get cliff rocks, rocks at the water's edge and terrace walls built of stones with vines, as Capraia has. Off = their bare ground and flat, dark terrace faces as before v1.125. Switching rebuilds the whole scene.", func():
		Island.dress_others = not Island.dress_others
		Island.reset()
		if rebuild_hook.is_valid():
			rebuild_hook.call())
	nat_btn = _button(more_box, " Natural terraces: %s " % ("on" if Island.natural else "off"), "L3: terrace walls wander along the hill's contours, are lower on gentle ground, end raggedly and have more steps. Off = the even, ruled terraces. Switching rebuilds the whole scene and changes ground heights a little: do it before you start a town.", func():
		Island.natural = not Island.natural
		Island.reset()
		if rebuild_hook.is_valid():
			rebuild_hook.call())
	psz_btn = _button(more_box, " Piazza size counts: %s " % ("on" if bool(Towns.cfg.piazza.counts) else "off"), "L2: from Village up a town level asks for a piazza of a least size with buildings round part of its edge. Off = town levels ask what they did before v1.121", func():
		Towns.cfg.piazza.counts = not bool(Towns.cfg.piazza.counts)
		psz_btn.text = " Piazza size counts: %s " % ("on" if bool(Towns.cfg.piazza.counts) else "off")
		refresh(false))
	StoneWall.ready()
	pzl_btn = _button(more_box, " Piazza stonework: %s " % ("new" if StoneWall.on else "old"), "Piazza look run: a levelled piazza's walls and kerb are built of separate stones. Old = the flat stone picture and the cream kerb, as before v1.292. Looks only", func():
		StoneWall.on = not StoneWall.on
		pzl_btn.text = " Piazza stonework: %s " % ("new" if StoneWall.on else "old")
		services_changed())
	pzw_btn = _button(more_box, " Piazza wall: %s " % StoneWall.style_name(), "Piazza look run: how rough the stone walls are laid: in between (rough rows, built by a town) or dry-stone (a farmer's terrace wall). Looks only", func():
		StoneWall.next_style()
		pzw_btn.text = " Piazza wall: %s " % StoneWall.style_name()
		services_changed())
	pzf_btn = _button(more_box, " Piazza floor: %s " % StoneWall.floor_kind, "Piazza look run: what the piazza is paved with: slabs (large flat stones) or cobbles (small round ones). Step treads are cobbles either way. Needs 'Piazza stonework: new'. Looks only", func():
		StoneWall.floor_kind = "cobbles" if StoneWall.floor_kind == "slabs" else "slabs"
		pzf_btn.text = " Piazza floor: %s " % StoneWall.floor_kind
		services_changed())
	pad_btn = _button(more_box, " Piazza levelling: %s " % ("on" if Levelling.on else "off"), "L1: a well's piazza on a slope is a flat platform with a retaining wall and steps, and levelling costs stone. Off = the piazza lies on the slope as before", func():
		Levelling.on = not Levelling.on
		pad_btn.text = " Piazza levelling: %s " % ("on" if Levelling.on else "off")
		refresh(true))
	top_btn = _button(more_box, " House levels 4 and 5: %s " % ("on" if Households.top_level() > 3 else "off"), "H1: houses can move up to level 4 (merchant or captain) and 5. Off = level 3 is the top again; houses already higher stay as they are", func():
		Households.cfg["levels_most"] = 3 if Households.top_level() > 3 else 99
		top_btn.text = " House levels 4 and 5: %s " % ("on" if Households.top_level() > 3 else "off")
		refresh(false))
	needs_btn = _button(more_box, " Needs after Manor Lords: %s " % ("on" if Households.needs_new() else "off"), "S5: level 2 also asks for plain cloth; level 3 for cloth and clothing but not pottery, and moving up to level 3 takes roof tiles (or slate). Off = the needs as they were before v1.118", func():
		Households.set_needs_new(not Households.needs_new())
		needs_btn.text = " Needs after Manor Lords: %s " % ("on" if Households.needs_new() else "off")
		refresh(false))
	mat_btn = _button(box, look_text.call(), "W1: the look of each town's well and piazza. By families: it grows with the town (thresholds in data/towns.json). Press to step through the five looks.", func():
		Towns.look = (Towns.look + 1) % 6
		mat_btn.text = look_text.call()
		services_changed())
	speed_btn = _button(box, " Families arrive: %s " % Growth.speed, "How fast time passes for arrivals: slow, fast or paused", func():
		var order: Array = (Growth.cfg.speed_order as Array).filter(func(x): return RealCarry.on or str(x) != "fastest")   # x10 came with the long day
		Growth.speed = order[(order.find(Growth.speed) + 1) % order.size()]
		speed_btn.text = " Families arrive: %s " % Growth.speed
		_households_panel())
	more_btn = _button(box, " Test tools + " if Play.on else " Test tools - ", "The switches and ready-made layouts used for testing the look of the town. Folded away while the game rules are on.", func():
		more_box.visible = not more_box.visible
		more_btn.text = " Test tools - " if more_box.visible else " Test tools + ")
	_group_test_switches()
	box.add_child(more_box)
	more_box.visible = not Play.on
	box = more_box                                           # everything below goes into the fold
	_play_buttons()
	grow_btn = _button(box, " Growth: on " if Growth.on else " Growth: off ", "v1.34: with growth on, the town is not built all at once. Families arrive one at a time; each builds a small house on a free plot near the middle or adds a floor to a house that has room. Off = every plot built to its full height, as before.", func():
		Growth.on = not Growth.on
		if Growth.on:
			Growth.families = int(Growth.cfg.start)
		grow_btn.text = " Growth: on " if Growth.on else " Growth: off "
		refresh(false))
	_button(box, " + %d families " % int(Growth.cfg.step), "Growth: bring this many families at once", func():
		if Growth.on:
			Growth.families = mini(Growth.families + int(Growth.cfg.step), maxi(Growth.room, Growth.families))
			refresh(false))
	life_btn = _button(box, " Yard things: on " if YardLife.on else " Yard things: off ", "v1.32: pots, washing lines, woodpiles, barrels, benches and wells behind the houses, in courtyards and in back yards, chosen by what each house is used for.", func():
		YardLife.on = not YardLife.on
		life_btn.text = " Yard things: on " if YardLife.on else " Yard things: off "
		refresh())
	uses_btn = _button(box, " Uses: on " if Uses.on else " Uses: off ", "v1.29, first zoning build: each plot is given a use automatically. Shops gather at junctions and on busy lanes, workshops at the edge of the town and by dead ends, the rest are homes. Off = every plot is a home, as before.", func():
		Uses.on = not Uses.on
		uses_btn.text = " Uses: on " if Uses.on else " Uses: off "
		refresh())
	fill_btn = _button(box, " Gap filling: on " if Plots.fill_on else " Gap filling: off ", "v1.20: houses stretch back to meet a lane or a neighbour, leftover corners are added to the house beside them or become a new plot, and slivers are paved. Off = the v1.19 plots.", func():
		Plots.fill_on = not Plots.fill_on
		fill_btn.text = " Gap filling: on " if Plots.fill_on else " Gap filling: off "
		refresh())
	rows_btn = _button(box, " Tidier rows: off " if PlotRows.off else " Tidier rows: on ", "v1.347: houses in a row fit together better: the last house of a row takes in the scrap beside it, and small gaps close. v1.349: at a sharp junction the corner house grows until it meets the rows on both sides. v1.350: where two lanes come together slowly the row ends in one house as wide as the others, then paving. v1.351: the backs of a row stand on one straight line, and the rows of two lanes run back until they meet. v1.352: a small loop of lane keeps its ring of houses, and they take in the scraps in the middle. (data/plots.json -> rows, with one on/off line for each part.) Off = rows as in v1.346. Shapes not approved yet are planned again at once. Approved and built houses never change.", func():
		PlotRows.off = not PlotRows.off
		rows_btn.text = " Tidier rows: off " if PlotRows.off else " Tidier rows: on "
		zd_plan_again()
		refresh())
	if hill:
		slope_btn = _button(box, " Steepness rules: on " if Plots.slope_on else " Steepness rules: off ", "v1.27: on steeper land houses are narrower and shallower, a front is kept short where the lane climbs along it, and land that is too steep is left empty. Off = the same plots as on flat ground.", func():
			Plots.slope_on = not Plots.slope_on
			slope_btn.text = " Steepness rules: on " if Plots.slope_on else " Steepness rules: off "
			refresh())
	_button(box, " Ground: %s " % LAND_NAMES[land], "Switches the land: flat, the test hillside (v1.22), or the valley by the sea (v1.30: a valley running down to a beach, with cliffs, farm terraces and wild slopes). Lanes follow the ground (steps where it is steep), each house has a level floor at the height of the lane at its door. What you drew is kept.", func():
		land = LANDS[(LANDS.find(land) + 1) % LANDS.size()]
		hill = land != "flat"
		if reload.is_valid():
			reload.call())
	if panel_extra.is_valid():
		panel_extra.call(box)
	var ex := Label.new()
	ex.text = "Ready-made layouts"
	box.add_child(ex)
	for e in plots.cfg.examples:
		_button(box, " %s " % e.short, e.label + ". Replaces what is drawn.", func(): load_example(e.name))
	var hp := PanelContainer.new()
	hp.anchor_top = 1.0
	hp.anchor_bottom = 1.0
	hp.offset_left = 12
	hp.offset_bottom = -58                                   # clear of the time-of-day bar
	hp.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color(0.08, 0.08, 0.08, 0.72)
	hsb.set_corner_radius_all(6)
	hsb.set_content_margin_all(8)
	hp.add_theme_stylebox_override("panel", hsb)
	hp.visible = false
	layer.add_child(hp)
	picker = PanelContainer.new()                           # the function picker (v1.57): bottom middle, clear of both panels
	picker.anchor_left = 0.5
	picker.anchor_right = 0.5
	picker.anchor_top = 1.0
	picker.anchor_bottom = 1.0
	picker.offset_bottom = -64
	picker.grow_horizontal = Control.GROW_DIRECTION_BOTH
	picker.grow_vertical = Control.GROW_DIRECTION_BEGIN
	picker.add_theme_stylebox_override("panel", GameUI.panel_style(true))
	picker.visible = false
	layer.add_child(picker)
	picker_box = VBoxContainer.new()
	picker.add_child(picker_box)
	hh_panel = Label.new()
	hh_panel.add_theme_font_size_override("font_size", 13)
	hp.add_child(hh_panel)
	_view_labels()
	game_ui = GameUI.new()
	game_ui.field = self
	game_ui.version_text = version_text
	add_child(game_ui)


## The next thing to do in the game, in a line or two.
func how_to_play() -> String:
	var approved := 0
	for h in _usable:
		if h.kind != "annex" and Play.is_approved(h):
			approved += 1
	if Towns.on and Towns.wells(services).is_empty() and plots.paths.is_empty():
		return "To start: choose Build and put the well on the blue ring by the cove (a spring). It founds your town. Then choose Roads and click a few points to draw a lane from the piazza along the shore; press Enter to finish."
	if plots.paths.is_empty():
		return "To start: with Roads chosen, click a few points on the ground near the shore, then press Enter. Plots appear beside the lane as outlines."
	if approved == 0:
		return "Next: choose Approve plots and drag over the outlines beside your lane. Families build only on approved plots."
	if Towns.on and Towns.wells(services).is_empty():
		return "Next: choose Build and put the well on the blue ring (a spring). The well founds your town: it brings water, and the piazza round it is the market place."
	if services.size() < 2:
		return "Next: Build a shrine and a wood store near the houses, and a fish stall on the piazza round the well. Each costs coin; rent comes in on rent day."
	if (trade.get("boats", {}) as Dictionary).is_empty():
		return "Next, food: choose Functions, click a house near the shore and make it a fishing family. Then Build a fish stall; a plain home in reach of it gives the seller."
	return "%d plots approved, %d with a house. Hover over the numbers at the top to see who is served and when the next family comes." % [approved, Play.homes.size()]


## The line that goes with the chosen tool, for the game's tool bar (U1).
func tool_hint() -> String:
	var t := ""
	if tool == "draw" and cart_mode and drawing.is_empty():   # carts plan D1
		t = str(CartRoads.cfg.words.hint)
	elif tool == "draw":
		t = "Click the ground to start a path; click a lane to branch off it." if drawing.is_empty() else "%d point%s. Enter, a double-click or a right-click finishes; Esc gives it up." % [drawing.size(), "" if drawing.size() == 1 else "s"]
	elif tool == "use":
		t = "Click a house or a placed building to see it. For a house, choose its function from the list."
	elif tool == "select":
		t = "Click a house or a building to see it. Choose a tool below to build; Esc comes back here."
	elif tool == "paint":
		t = "Hold the left button and drag over houses to make each %s. Houses that cannot be one are skipped." % str(Uses.cfg.uses[brush_use].now).replace("'s house", "").replace(" house", "")
	elif tool == "edit":                                      # plan G1
		t = edit_hint()
	elif tool == "zone":                                      # plot drawing
		t = zd_hint()
	elif tool == "approve":
		t = "Hold the left button and drag over the outlined plots to %s. Shift does the opposite." % ("approve them" if brush_add else "take approval back")
	elif tool == "place":
		if Towns.is_piazzetta(place_kind):                      # B5: three clicks, said in words
			t = "A piazzetta is drawn with three clicks: one corner, the other end of that side, then how deep. Right-click or Esc starts again."
		elif place_kind == "pier":                              # H1
			t = str(Piers.cfg.words.hint) if Piers.on else "The Pier tool is switched off (Test tools)."
			if Piers.on and berths_on and land == "island":       # H2
				t += " " + str(harbour_cfg().berths.shade.hint)
		elif place_kind == "quay":                              # Q1
			t = quays().hint()
		elif place_kind == "dockhouse" and dockhouse_fixed() and land == "island":   # H3
			t = str(harbour_cfg().dockhouse.words.hint)
		else:
			t = "Click the ground to place a %s (serves %s)." % [place_text(), Households.cfg.services[place_kind].serves]
	else:
		t = "Click a lane to delete it, or a placed thing to take it away."
	if water_shown():                                         # W1: what the marking along the lanes means, or what the stretch under the mouse says
		var wh := water_hint(_hover) if _hover_ok else ""
		t += "\n" + (wh if wh != "" else str(WaterLine.cfg.words.legend))
	if note != "":
		t += "\n" + note
	return t


func _status() -> void:
	if game_ui:
		game_ui.update.call_deferred()
	var s := plots.summary()
	var t := ""
	if tool == "draw":
		if drawing.is_empty():
			t = "Click the ground to start a path. Click on a lane to branch off it."
		else:
			t = "%d point%s. Keep clicking; finish with Enter, a double-click or a right-click (Esc gives it up). Click the first point to close a loop, or an existing lane to join it." % [drawing.size(), "" if drawing.size() == 1 else "s"]
	elif tool == "use" or tool == "select":
		t = "Click a house: a list opens with what it is and what it can be. Click a line to choose."
		if note != "":
			t += "\n" + note
	elif tool == "approve":
		t = "Hold the left button and drag over the outlined plots to %s. Shift does the opposite." % ("approve them (they turn green)" if brush_add else "take approval back")
		if note != "":
			t += "\n" + note
	elif tool == "place":
		t = "Click the ground to place a %s (serves %s). Click the Place button again for the next thing." % [place_text(), Households.cfg.services[place_kind].serves]
		if note != "":
			t += "\n" + note
	else:
		t = "Click a lane to delete it, or a placed thing to remove it."
	if Play.on:
		t += "\n\n" + how_to_play()
	t += "\n\n%d path%s, %d m of lane\n%d houses, %d closed block%s" % [s.paths, "" if s.paths == 1 else "s", int(round(s.length)), s.houses, s.blocks, "" if s.blocks == 1 else "s"]
	if not use_counts.is_empty() and not Play.on:
		t += "\n%d homes, %d shops, %d workshops\nroom for about %d households" % [use_counts.home, use_counts.shop, use_counts.workshop, use_counts.households]
		if Uses.choices.size() > 0:
			t += "\n%d use%s chosen by you" % [use_counts.get("chosen", 0), "" if use_counts.get("chosen", 0) == 1 else "s"]
			if Uses.refused > 0:
				t += " (%d more resting: no house there now, or it cannot take the use)" % Uses.refused
	if Growth.on:
		t += "\nGrowing: %d of %d families settled%s" % [Growth.settled, Growth.room, "" if Growth.settled < Growth.room else " (full: draw more lanes)"]
	if reach_note != "":
		t += "\n" + reach_note
	if view == "boxes":
		t += "\n\nBoxes"
		for u in function_list():
			t += "\n%s: %s" % [Uses.cfg.uses[u].colour_name, (Uses.cfg.uses[u].label as String).to_lower()]
		for k in service_order():
			var sv: Dictionary = Households.cfg.services.get(k, {})
			t += "\n%s: %s" % [sv.get("box_name", "grey"), sv.get("name", k)]
		t += "\noutline: a plot with no house yet"
	elif view == "uses":
		t += "\n\nUse colours\nsand: homes\nred: shop on the ground floor\nblue: workshop on the ground floor"
	elif not show_houses:
		t += "\n\nPlot colours\ntan: along an open lane (%d)\nblue: runs through a shallow block (%d)\norange: back to back (%d)\ngreen: round a courtyard (%d)\nred: cut shallower to fit (%d)\npurple: wedge house (%d)\nteal: new plot in a gap (%d)\npale: piece added to the house beside it (%d)\n%d houses stretched back" % [s.strip, s.through, s.pair, s.edge, s.cut, s.wedge, s.infill, s.annex, s.stretched]
	status.text = t


# ---------------------------------------------------------------- plot drawing (D1 to D5, 16 Dec 2026)
## The tool "zone" (the plot button with the switch "Draw plots" on): points clicked round a piece of ground,
## snapped to lane edges, piazza edges and house corners; the tick cuts the shape to the free ground and the
## game's planner fills it. Rules and state in plot_draw.gd (class PlotDraw); the buttons are game_ui.gd's.
var zd_fill_mi: MeshInstance3D
var zd_line_mi: MeshInstance3D
var zd_fill_mat: StandardMaterial3D
var zd_line_mat: StandardMaterial3D
var zd_hover := {}                       # the snapped point under the mouse ({} = none)
var zd_drag := -1                        # the dot being pulled (-1 = none)
var zd_drag_zone := -1                   # whose dot: a zone's id, or -1 for the shape being drawn
var zd_drag_moved := false
var zd_hand := false                     # the pointer shows a hand
var zd_ms := {}                          # how long things took: "tick", "plus", ... (ms)
var _zd_rings_key := ""
var _zd_rings_c := []
var _zd_obst_c := []
var _zd_cam_key := ""
var _zd_fill_ver := -1


func zd_on() -> bool:
	return Play.on and PlotDraw.on()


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
	return "%d|%d|%d|%d|%d|%d" % [plots.lines.size(), plots.paths.size(), _usable.size(), PlotDraw.version, Play.fixed.size(), services.size()]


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
		var sh := service_shape(s)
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
	zd_ms["t0"] = Time.get_ticks_msec()
	var said := zd_plan(ids)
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
	var town_houses: Array = plots.houses                     # v1.310: the town's own houses and yards, put back at the end
	var town_rows: Array = plots.yard_rows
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
	var watered := _keep_watered(fresh)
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
	plots.yard_rows = town_rows
	z.erase("planning")
	z["why"] = "" if n > 0 else Suggest.why_none(dry, steep)
	if not keep.is_empty() or n > 0:
		z["had"] = true
	return {"n": n, "why": z.why}


# ---- drawing

func _zd_mats() -> void:
	if zd_fill_mat != null:
		return
	zd_fill_mat = StandardMaterial3D.new()
	zd_fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	zd_fill_mat.vertex_color_use_as_albedo = true
	zd_fill_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	zd_fill_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	zd_line_mat = zd_fill_mat.duplicate()
	zd_line_mat.no_depth_test = true                           # the outline lies on the ground and never sinks into a terrace
	zd_line_mat.render_priority = 10
	zd_fill_mi = MeshInstance3D.new()
	zd_fill_mi.name = "PlotDrawFill"
	zd_fill_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(zd_fill_mi)
	zd_line_mi = MeshInstance3D.new()
	zd_line_mi.name = "PlotDrawLines"
	zd_line_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(zd_line_mi)


func _zd_draw_all() -> void:
	_zd_fill_ver = -1
	_zd_draw_fill()
	_zd_draw_lines()


## The highest ground round a spot (so a line never dips under a terrace edge).
func _zd_y(q: Vector2) -> float:
	var y := height(q.x, q.y)
	for o in [Vector2(0.35, 0), Vector2(-0.35, 0), Vector2(0, 0.35), Vector2(0, -0.35)]:
		y = maxf(y, height(q.x + o.x, q.y + o.y))
	return y


## Lightly tinted ground over a zone, in metre squares that follow the ground, cut exactly at its edge.
func _zd_tint(mb: MeshBuilder, poly: PackedVector2Array, holes: Array, col: Color, lift: float) -> void:
	var bb := PlotDraw._bb(poly)
	var s := 1.0
	var x0 := floorf(bb.position.x)
	var z0 := floorf(bb.position.y)
	var nx := int(ceil((bb.end.x - x0) / s))
	var nz := int(ceil((bb.end.y - z0) / s))
	for i in nx:
		for j in nz:
			var a := Vector2(x0 + i * s, z0 + j * s)
			var cell := PackedVector2Array([a, a + Vector2(s, 0), a + Vector2(s, s), a + Vector2(0, s)])
			var c := a + Vector2(s, s) * 0.5
			var skip := false
			for h in holes:
				if Geometry2D.is_point_in_polygon(c, h):
					skip = true
			if skip:
				continue
			var all_in := true
			for q in cell:
				if not Geometry2D.is_point_in_polygon(q, poly):
					all_in = false
					break
			var parts := [cell] if all_in else Geometry2D.intersect_polygons(cell, poly)
			for part in parts:
				var pp: PackedVector2Array = part
				if pp.size() < 3 or Geometry2D.is_polygon_clockwise(pp) != Geometry2D.is_polygon_clockwise(cell):
					continue
				var tri := Geometry2D.triangulate_polygon(pp)
				for t in range(0, tri.size(), 3):
					mb.tri("zfill", _g3(pp[tri[t]], lift), _g3(pp[tri[t + 1]], lift), _g3(pp[tri[t + 2]], lift), Vector3.UP, col)


## The zones' ground (and, from D2, their planned houses): drawn again only when something changed.
func _zd_draw_fill() -> void:
	if not is_inside_tree():
		return
	_zd_mats()
	if _zd_fill_ver == PlotDraw.version:
		return
	_zd_fill_ver = PlotDraw.version
	var mb := MeshBuilder.new()
	if zd_on():
		for zid in PlotDraw.zones:
			var z: Dictionary = PlotDraw.zones[zid]
			if tool == "zone":
				_zd_tint(mb, z.poly, z.holes, PlotDraw.colour("picked_tint" if int(zid) == PlotDraw.picked else "tint"), 0.1)
			for pid in z.houses:
				_zd_house(mb, z.houses[pid])
	zd_fill_mi.mesh = mb.commit({"zfill": zd_fill_mat})
	zd_fill_mi.visible = zd_on() and (tool == "zone" or not PlotDraw.zones.is_empty())
	zd_fill_mi.visible = zd_fill_mi.visible and (show_houses or view == "boxes")


## D2: a planned house as a plain plot: filled, a thin edge, and its front marked (blue while no lane or
## piazza reaches it, D4). No stripes, no line down the middle.
func _zd_house(mb: MeshBuilder, h: Dictionary) -> void:
	var q: Array = h.poly
	var cc: Vector2 = h.c
	var fill := PlotDraw.colour("plot")
	for k in range(1, q.size() - 1):
		mb.tri("zfill", _g3(q[0], 0.13), _g3(q[k], 0.13), _g3(q[k + 1], 0.13), Vector3.UP, fill)
	for x in h.get("annexes", []):
		var xq: Array = x.poly
		for k in range(1, xq.size() - 1):
			mb.tri("zfill", _g3(xq[0], 0.13), _g3(xq[k], 0.13), _g3(xq[k + 1], 0.13), Vector3.UP, Color(fill, fill.a * 0.7))
	var edge := PlotDraw.colour("plot_edge")
	for k in q.size():
		var a: Vector2 = (q[k] as Vector2) + (cc - q[k]).normalized() * 0.12
		var b: Vector2 = (q[(k + 1) % q.size()] as Vector2) + (cc - q[(k + 1) % q.size()]).normalized() * 0.12
		var n := Vector2(-(b - a).y, (b - a).x).normalized() * 0.06
		mb.quad("zfill", _g3(a - n, 0.15), _g3(a + n, 0.15), _g3(b + n, 0.15), _g3(b - n, 0.15), Vector3.UP, edge)
	if q.size() >= 2:                                         # the front: a broad bar just inside its first side
		var a: Vector2 = q[0]
		var b: Vector2 = q[1]
		var inn := Vector2(-(b - a).y, (b - a).x).normalized()
		if inn.dot(cc - (a + b) * 0.5) < 0.0:
			inn = -inn
		var t := (b - a).normalized() * 0.3
		var col := PlotDraw.colour("front_noroad" if not bool(h.get("road", true)) else "front")
		mb.quad("zfill", _g3(a + t + inn * 0.15, 0.17), _g3(b - t + inn * 0.15, 0.17), _g3(b - t + inn * 0.65, 0.17), _g3(a + t + inn * 0.65, 0.17), Vector3.UP, col)


## A line on the ground, `w` metres wide, dashed (`on` and `gap` metres) or not.
func _zd_line(mb: MeshBuilder, pts: PackedVector2Array, w: float, col: Color, on := 0.0, gap := 0.0, lift := 0.15, closed := false) -> void:
	var q := pts.duplicate()
	if closed and q.size() > 2:
		q.append(q[0])
	var run := 0.0
	var step := maxf(0.4, w * 2.0)
	for i in q.size() - 1:
		var a := q[i]
		var b := q[i + 1]
		var L := a.distance_to(b)
		if L < 0.01:
			continue
		var t := (b - a) / L
		var n := Vector2(-t.y, t.x) * (w * 0.5)
		var k := int(ceil(L / step))
		for j in k:
			var p0 := a + t * (L * j / k)
			var p1 := a + t * (L * (j + 1) / k)
			var mid := run + L * (j + 0.5) / k
			if on > 0.0 and fmod(mid, on + gap) > on:
				continue
			var y0 := _zd_y(p0) + lift
			var y1 := _zd_y(p1) + lift
			mb.quad("zline", _v3(p0 - n, y0), _v3(p0 + n, y0), _v3(p1 + n, y1), _v3(p1 - n, y1), Vector3.UP, col)
		run += L


func _zd_disc(mb: MeshBuilder, p: Vector2, r: float, col: Color, lift := 0.2) -> void:
	var y := _zd_y(p) + lift
	var c := _v3(p, y)
	var m := 14
	for k in m:
		var a := TAU * k / m
		var b := TAU * (k + 1) / m
		mb.tri("zline", c, _v3(p + Vector2(cos(a), sin(a)) * r, y), _v3(p + Vector2(cos(b), sin(b)) * r, y), Vector3.UP, col)


## The outline being drawn (dashed, with the line to the pointer), the picked zone's outline and dots, and
## where the pointer snaps. Widths in screen points, so they look the same at every zoom.
func _zd_draw_lines() -> void:
	if not is_inside_tree():
		return
	_zd_mats()
	_zd_draw_fill()
	var mb := MeshBuilder.new()
	if zd_on() and tool == "zone":
		var rings := zd_rings()
		var focus: Vector2 = _hover
		var d := PlotDraw.drawing
		if not d.is_empty():
			focus = d[-1].p
		elif PlotDraw.picked >= 0 and PlotDraw.zones.has(PlotDraw.picked):
			focus = PlotDraw.zones[PlotDraw.picked].at
		var mpp := 1.0 / _zd_ppm(focus)
		var lc := PlotDraw.colour("line" if PlotDraw.snap_on else "line_off")
		var dark := Color(0.17, 0.13, 0.09, 0.85)
		if not d.is_empty():
			var o := PlotDraw.outline(d, rings, false)
			_zd_line(mb, o, mpp * 5.0, dark, 0.0, 0.0, 0.14)
			_zd_line(mb, o, mpp * 3.0, lc, mpp * 11.0, mpp * 7.0, 0.16)
			if not zd_hover.is_empty() and zd_drag < 0:
				var to := PlotDraw.link(d[-1], zd_hover, rings)
				_zd_line(mb, to, mpp * 2.0, Color(lc, 0.75), mpp * 8.0, mpp * 7.0, 0.16)
				if d.size() >= 2:
					var back := PlotDraw.link(zd_hover, d[0], rings)
					_zd_line(mb, back, mpp * 1.5, Color(lc, 0.4), mpp * 6.0, mpp * 9.0, 0.16)
				var shape := PlotDraw.outline(d + [zd_hover], rings)
				if shape.size() >= 3:
					_zd_preview_tint(mb, shape)
		for zid in PlotDraw.zones:
			var z: Dictionary = PlotDraw.zones[zid]
			var mine := int(zid) == PlotDraw.picked
			_zd_line(mb, z.poly, mpp * (3.0 if mine else 2.0), Color(1, 1, 1, 0.95 if mine else 0.55), mpp * 11.0, mpp * 7.0, 0.15, true)
		for i in _zd_dots().size():
			var p: Vector2 = _zd_dots()[i].p
			var first := i == 0 and not d.is_empty()
			_zd_disc(mb, p, mpp * 7.0, dark, 0.2)
			_zd_disc(mb, p, mpp * 5.0, PlotDraw.colour("dot_first" if first else "dot"), 0.22)
		if not zd_hover.is_empty():
			var snapped := str(zd_hover.ring) != ""
			_zd_disc(mb, zd_hover.p, mpp * (6.0 if snapped else 3.5), dark, 0.24)
			_zd_disc(mb, zd_hover.p, mpp * (4.0 if snapped else 2.0), PlotDraw.colour("snap") if snapped else Color.WHITE, 0.26)
	zd_line_mi.mesh = mb.commit({"zline": zd_line_mat})
	zd_line_mi.visible = zd_on() and tool == "zone"
	if game_ui:
		game_ui.zone_buttons_place()


## While drawing: the free ground the shape would get, lightly tinted (houses only come after the tick).
var _zd_prev_key := ""
var _zd_prev_pieces := []
func _zd_preview_tint(mb: MeshBuilder, shape: PackedVector2Array) -> void:
	var key := str(shape) + _zd_key()
	if key != _zd_prev_key:
		_zd_prev_key = key
		_zd_prev_pieces = PlotDraw.cut(shape, zd_obstacles())
	for pc in _zd_prev_pieces:
		var tri := Geometry2D.triangulate_polygon(pc.poly)
		var col := PlotDraw.colour("tint")
		for t in range(0, tri.size(), 3):
			var a: Vector2 = pc.poly[tri[t]]
			var b: Vector2 = pc.poly[tri[t + 1]]
			var c: Vector2 = pc.poly[tri[t + 2]]
			mb.tri("zline", _v3(a, _zd_y(a) + 0.12), _v3(b, _zd_y(b) + 0.12), _v3(c, _zd_y(c) + 0.12), Vector3.UP, Color(col, col.a * 0.7))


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


## A9 (v1.346): the round buttons beside a shape being drawn never take a click that was meant for the next point. They come with the third
## point, stand on the side where the shape is already drawn (the next point goes beyond the line from the last point to the first), clear of
## its lines and never put under the pointer, and stay there; and for a moment after they come or move, a click there is a click on the ground.
var _zd_spot_shown := Vector2(-1e5, -1e5)
var _zd_spot_ms := 0                                           # when they came there
var _zd_spot_at := -1                                          # which of the eight places round the shape
func _zd_spot_draw(sc: PackedVector2Array, bb: Rect2, mouse: Vector2) -> Vector2:
	var vs := get_viewport().get_visible_rect().size
	var g := bb.grow(75.0)
	var cands := [g.position, Vector2(g.get_center().x, g.position.y), Vector2(g.end.x, g.position.y), Vector2(g.end.x, g.get_center().y),
		g.end, Vector2(g.get_center().x, g.end.y), Vector2(g.position.x, g.end.y), Vector2(g.position.x, g.get_center().y)]
	var n := sc.size()
	var mid := (sc[0] + sc[n - 1]) * 0.5
	var c := Vector2.ZERO
	for q in sc:
		c += q / float(n)
	var drawn := (sc[0] - sc[n - 1]).orthogonal().normalized()   # from the open side to the drawn side
	if drawn.dot(c - mid) < 0.0:
		drawn = -drawn
	var from := float(PlotDraw.cfg.buttons_from_px)
	var best := -1
	var bs := -INF
	for i in cands.size():
		var cc := Vector2(clampf(cands[i].x, 100.0, vs.x - 100.0), clampf(cands[i].y, 70.0, vs.y - 190.0))
		cands[i] = cc
		var d := INF
		for k in n:
			d = minf(d, Geometry2D.get_closest_point_to_segment(cc, sc[k], sc[(k + 1) % n]).distance_to(cc))
		if Geometry2D.is_point_in_polygon(cc, sc):
			d = 0.0
		var dm := cc.distance_to(mouse)
		var behind := drawn.dot(cc - mid)
		if i == _zd_spot_at and _zd_spot_shown.x > -1e4 and d >= from and behind > 0.0:
			return cc                                                # it stands well where it is
		var score := behind if d >= from and dm >= float(PlotDraw.cfg.buttons_mouse_px) else minf(d, dm) - 1e5
		if score > bs:
			bs = score
			best = i
	_zd_spot_at = best
	return cands[best]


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


func zd_hint() -> String:
	PlotDraw.ready()
	var d := PlotDraw.drawing
	var sn := PlotDraw.say("snap_on" if PlotDraw.snap_on else "snap_off")
	if d.is_empty() and PlotDraw.picked < 0:
		return PlotDraw.say("start") + ". " + (PlotDraw.say("more_tip") % sn)
	if not d.is_empty():
		var head := PlotDraw.say("more") if d.size() >= int(PlotDraw.cfg.min_points) else "%d point%s" % [d.size(), "" if d.size() == 1 else "s"]
		return head + ". " + (PlotDraw.say("more_tip") % sn)
	var z: Dictionary = PlotDraw.zones[PlotDraw.picked]
	var n := (z.houses as Dictionary).size()
	var why := str(z.get("why", ""))
	var t := (PlotDraw.say("planned") % PlotDraw.houses_n(n)) if n > 0 else ((PlotDraw.say("none") % why) if why != "" else PlotDraw.say("drawn"))
	if bool(z.get("locked", false)):
		t += " " + PlotDraw.say("locked")
	return t + " " + (PlotDraw.say("more_tip") % sn)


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
	var town_rows: Array = plots.yard_rows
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
	plots.yard_rows = town_rows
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



# ---------------------------------------------------------------- speed plan F2: draw only what changed
## Each drawing step keeps a short record (a key) of everything it was last drawn from, and skips itself when that is
## the same. No single "did anything change?" test. The families' day and settling always run. Switch: Test tools,
## "Draw only what changed" (data/play.json f2_on; --noredrawskip). --redrawcheck: after each rebuild every step is
## drawn again with nothing skipped and the results compared, and every house is held against what it should be now (houses_stale).
## Drawing it all twice is slow, so --redrawcheck=20 does that at one rebuild in twenty; the houses are looked at every time.
## Before a release: tools/run/redraw_check.sh, on a late save.
static var f2_on := true
static var _f2_read := false
var _f2_keys := {}
var _f2_skipped := {}                    # step -> times skipped
var _f2_ran := {}                        # step -> times drawn
var _f2_uphill_keep := {}                # house id -> {"buried", "doors"} as _uphill left them
var _f2_sig := {}                        # this rebuild's shared pieces of the keys
var _f2_checking := false
var f2_faults := []                      # the redraw check's differences


var _f2_this := []                       # the steps skipped in the latest rebuild
func _f2_begin() -> void:
	_f2_this = []
	var geo := PackedStringArray()
	var life := PackedStringArray()
	for h in plots.houses:
		var g := "%s|%s|%s|%s|%s|%s|%s|%s|%s" % [house_id(h), str(h.get("kind", "")), str(h.get("poly", [])), str(h.get("floor_y", 0.0)), str(h.get("faces", [])), str(h.get("local", [])), str(h.get("yaw", 0.0)), str(h.has("cottage")), str(h.get("floors", 0))]
		geo.append(g)
		life.append(g + "|%s|%s|%s" % [str(h.get("use", "")), str(h.get("seed", 0)), str(h.get("key", ""))])
	if OS.get_cmdline_user_args().has("--f2why"):
		var cur := {}
		for g in geo:
			cur[g.get_slice("|", 0) + g.get_slice("|", 1)] = g
		var was: Dictionary = get_meta("f2_geo", {})
		for k in cur:
			if was.has(k) and was[k] != cur[k]:
				var a: PackedStringArray = str(was[k]).split("|")
				var b: PackedStringArray = str(cur[k]).split("|")
				for i in mini(a.size(), b.size()):
					if a[i] != b[i]:
						print("F2 geo: house %s field %d: %s -> %s" % [k, i, a[i].left(60), b[i].left(60)])
			elif not was.has(k) and not was.is_empty():
				print("F2 geo: new house " + k)
		set_meta("f2_geo", cur)
		var svs := []
		for sv in services:
			svs.append(var_to_str(sv).md5_text())
		var was_s: Array = get_meta("f2_svc", [])
		for i in mini(svs.size(), was_s.size()):
			if svs[i] != was_s[i]:
				print("F2 svc: %s changed: %s" % [str(services[i].kind), var_to_str(services[i]).left(200)])
		set_meta("f2_svc", svs)
	var places := []                                          # where each placed thing stands and how big (not its day's state)
	for sv in services:
		places.append([str(sv.kind), sv.at, sv.get("y", 0.0), sv.get("pad_y", 0.0), sv.get("turn", 0), sv.get("dir", null), sv.get("size", null), sv.has("site"), sv.get("house", null), sv.get("pts", null), sv.get("off", null),
			sv.get("piazza_r", 0.0), sv.get("piazza_poly", null)])       # G3: a piazza made bigger: the hill is cut away under the new paving at once (its grass lay over it until the level changed)
	_f2_sig = {"geo": "\n".join(geo).md5_text(), "life": "\n".join(life).md5_text(), "places": str(hash(places)),
		"lanes": str(hash(plots.paths)) + str(hash(lane_ys)), "svc": str(hash(services)),
		"look": "%s|%s|%s|%s|%s|%s" % [str(show_houses), view, str(hill), str(maps_rect()), str(Palette.idx), str(StoneRun.on("hill"))]}


func _f2_skip(step: String, key: String) -> bool:
	if not _f2_read:
		_f2_read = true
		Play.ready()
		f2_on = bool(Play.cfg.get("redraw_skip", {}).get("on", true))
	if not f2_on or _f2_checking or OS.get_cmdline_user_args().has("--noredrawskip"):
		_f2_keys[step] = key
		_f2_ran[step] = int(_f2_ran.get(step, 0)) + 1
		return false
	if OS.get_cmdline_user_args().has("--f2why") and _f2_keys.has(step) and _f2_keys[step] != key:
		var o: PackedStringArray = str(_f2_keys[step]).split("|")
		var nw: PackedStringArray = key.split("|")
		var diff := []
		for i in mini(o.size(), nw.size()):
			if o[i] != nw[i]:
				diff.append(i)
		print("F2: %s drawn again: parts %s of its key changed" % [step, str(diff)])
	if _f2_keys.get(step, "") == key:
		_f2_skipped[step] = int(_f2_skipped.get(step, 0)) + 1
		_f2_this.append(step)
		return true
	_f2_keys[step] = key
	_f2_ran[step] = int(_f2_ran.get(step, 0)) + 1
	return false


func _f2_key_uphill() -> String:
	return "%s|%s|%s|%s|%s" % [_f2_sig.geo, _f2_sig.lanes, _f2_sig.places, _f2_sig.look, str(Levelling.on)]


func _f2_keep_uphill() -> void:
	_f2_uphill_keep = {}
	for h in plots.houses:
		_f2_uphill_keep[house_id(h) + "|" + str(h.get("kind", "")) + "|" + str(h.c)] = {"buried": (h.get("buried", {}) as Dictionary).duplicate(true), "doors": (h.get("doors", {}) as Dictionary).duplicate(true)}


func _f2_restore_uphill() -> void:
	for h in plots.houses:
		var k: String = house_id(h) + "|" + str(h.get("kind", "")) + "|" + str(h.c)
		var kept: Dictionary = _f2_uphill_keep.get(k, {"buried": {}, "doors": {}})
		h["buried"] = (kept.buried as Dictionary).duplicate(true)
		h["doors"] = (kept.doors as Dictionary).duplicate(true)


func _f2_key_lanes() -> String:
	var fronts := []
	for h in plots.houses:
		if str(h.get("kind", "")) != "annex" and h.has("path"):
			fronts.append([int(h.path), h.m, int(h.get("level", 1))])
	if StoneRun.on("stone"):                                   # S2: what lies beside a lane decides where its edging and walls run
		fronts.append([plots.wedges, plots.houses.map(func(h): return h.poly), true])
	return "%s|%s|%s|%s|%s" % [str(hash([plots.lines, lane_ys, fronts])), str(hash(Levelling.pads)), _f2_sig.look, str(lanes_plain), str(hash(Play.cfg.get("lane_surface", {}))) + str(Play.on)]


func _f2_key_yards() -> String:
	return "%s|%s|%s|%s|%s|%s|%s|%s" % [_f2_key_uphill(), str(hash(yards)), str(hash(plots.yard_rows)), str(block_paved()), str(hash(plots.wedges)), str(hash(_lane_looks)), _f2_sig.life, str(Plots.apron_reach)]


func _f2_key_life() -> String:
	return "%s|%s|%s|%s|%s|%s|%s" % [_f2_sig.life, _f2_sig.lanes, _f2_sig.places, _f2_sig.look, str(hash(yards)), str(YardLife.on), str(hash(cut))]


func _f2_key_buildings() -> String:
	var stalls := []                                          # what a stall shows: empty, a little (from 1), some (from 5), full (from 8)
	for st in trade.get("stalls", []):
		var n := int(st.get("stock", 0))
		stalls.append([int(st.get("service", -1)), 0 if n <= 0 else (1 if n < 5 else (2 if n < 8 else 3))])
	var levels := []
	for tid in Towns.ids():
		levels.append([tid, Towns.book(tid).get("level", 0)])
	return "%s|%s|%s|%s|%s|%s|%s|%s" % [_f2_sig.svc, _f2_sig.look, str(_well_looks()), str(KilnSmoke.on()), str(hash(stalls)), _f2_sig.lanes, str(hash(Chart.seen)), str(hash(levels))]


func _f2_key_ground() -> String:
	# v1.273: the trodden ground, plants and trees follow the shapes on the ground, not who lives there or how high a house is
	var shapes := []
	for h in plots.houses:
		shapes.append([str(h.kind), h.poly])
	return "%s|%s|%s|%s|%s|%s|%s" % [str(hash(shapes)), _f2_sig.lanes, _f2_sig.places, _f2_sig.look, str(hash(cut)), str(hash(yards)) + str(hash(court)), str(block_paved())]


## A digest of what a node draws: its meshes' points and colours, and every child's place.
func _f2_digest(n: Node) -> String:
	var parts := PackedStringArray()
	var walk := func(self_fn: Callable, x: Node) -> void:
		if x is MeshInstance3D and (x as MeshInstance3D).mesh != null:
			var m: Mesh = (x as MeshInstance3D).mesh
			parts.append(m.resource_path if m.resource_path != "" else _f2_mesh(m))   # (a model from a file never changes)
		if x is MultiMeshInstance3D and (x as MultiMeshInstance3D).multimesh != null:
			var mm: MultiMesh = (x as MultiMeshInstance3D).multimesh
			parts.append("%d/%d/%d" % [mm.instance_count, mm.visible_instance_count, hash(mm.buffer)])   # (without a window Godot keeps no places: 0 here)
		if x is Node3D and x != n:                             # (not its name: Godot renames a new node while the old one is still going)
			parts.append(x.get_class() + str((x as Node3D).transform) + str((x as Node3D).visible) + x.scene_file_path)
		for c in x.get_children():
			if not c.is_queued_for_deletion():
				self_fn.call(self_fn, c)
	walk.call(walk, n)
	parts.sort()                                              # (the order things hang in does not matter)
	return "\n".join(parts).md5_text()


## A mesh made in code: its points, colours and picture places, as one number for each surface.
func _f2_mesh(m: Mesh) -> String:
	var out := ""
	for i in m.get_surface_count():
		var d := RenderingServer.mesh_get_surface(m.get_rid(), i)
		out += "%d/%d/%d " % [int(d.get("vertex_count", 0)), hash(d.get("vertex_data", 0)), hash(d.get("attribute_data", 0))]
	return out


func _f2_outputs() -> Dictionary:
	var gc := get_parent().get_node_or_null("GroundCover") if get_parent() else null
	var out := {
		"lanes": _f2_digest(lanes_mi),
		"yards": _f2_digest(yards_mi) + _f2_digest(rows_mi) + _f2_digest(bases_mi),
		"life": _f2_digest(life_mi) + _f2_digest(life_props),
		"buildings": _f2_digest(services_node),
	}
	if gc != null:
		out["ground_plants"] = _f2_digest(gc)
		out["ground_wear"] = str(hash(gc.get("_wear")))
	var tr := get_parent().get_node_or_null("IslandTrees") if get_parent() else null
	if tr != null:
		out["ground_trees"] = _f2_digest(tr)
	out["uphill_yards"] = str(hash(yards))
	out["uphill_cut"] = str(hash(cut)) + "/" + str(hash(dug))
	out["uphill_houses"] = str(hash(plots.houses.map(func(h): return [h.get("buried", {}), h.get("doors", {})])))
	return out


static var _f2_every := -1               # --redrawcheck: how many rebuilds to one that is drawn again as a whole (0 = no check)
var _f2_no := 0                          # rebuilds so far
var f2_houses := 0                       # houses looked at by the check so far

static func f2_every() -> int:
	if _f2_every < 0:
		_f2_every = 0
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--redrawcheck"):
				_f2_every = maxi(1, int(a.trim_prefix("--redrawcheck").trim_prefix("=")))
	return _f2_every


## Is this rebuild one that is drawn again as a whole?
func _f2_whole() -> bool:
	return f2_every() > 0 and _f2_no % f2_every() == 0


## A5: every house, held against what it should be now. What a house is built from (house_spec) holds all of it that shows: outline, height,
## wall colour, wealth, stone, roof, doors and other pieces. It was kept when the house was drawn (house_drawn), so nothing has to be built to
## compare. Returns the faults in words.
const SPEC_WORDS := {"footprint": "outline", "pos": "place", "rot": "place", "base_y": "place", "floors": "height", "eaves": "height", "wealth": "wealth",
	"tint": "wall colour", "ground_tint": "wall colour", "trim": "trim", "shutter": "shutters", "stone_tint": "stone", "bare_tint": "stone", "mat_roof": "roof"}

func houses_stale() -> Array:
	var out := []
	if not show_houses:
		return out
	var want := {}
	for h in plots.houses:
		want[h.key] = h
	for key in house_nodes:
		if not want.has(key):
			out.append("a house that is gone still stands (%s)" % str(key).left(60))
	for key in want:
		var h: Dictionary = want[key]
		f2_houses += 1
		var at := "%d, %d" % [roundi(h.m.x), roundi(h.m.y)]
		if not house_nodes.has(key):
			out.append("the house at %s is not drawn" % at)
			continue
		if not (house_nodes[key] as Node3D).visible and _site_for(house_id(h)) == null:
			out.append("the house at %s is hidden, with no building site" % at)
		if h.has("cottage"):                                    # (a ready-made model: its label holds all that it is made of)
			continue
		var was: Dictionary = house_drawn[key].spec
		var now := house_spec(h.duplicate(), key, int(house_drawn[key].avoid))
		if str(was) != str(now):
			var what := {}
			for k in now:
				if str(was.get(k)) != str(now[k]):
					what[SPEC_WORDS.get(k, "pieces")] = true
			for k in was:
				if not now.has(k):
					what[SPEC_WORDS.get(k, "pieces")] = true
			out.append("the house at %s (%s) shows an old %s" % [at, str(h.use), ", ".join(what.keys())])
	return out


## --redrawcheck: after a rebuild, look at the houses, then draw every step again with nothing skipped and compare.
func _f2_check() -> void:
	if _f2_checking or f2_every() == 0:
		return
	for t in houses_stale():
		f2_faults.append(t)
		print("Redraw check: %s (rebuild %d, %s)" % [t, FreezeLog._redraws, str(get_meta("f2_label", ""))])
	if not _f2_whole():
		return
	var a := _f2_outputs()                                    # at once, in the same rebuild (nodes on their way out are not counted)
	_f2_checking = true
	_uphill()
	_draw_lanes()
	_draw_yards()
	_draw_life()
	services_changed()
	if after_refresh.is_valid():
		after_refresh.call()
	var b := _f2_outputs()
	_f2_checking = false
	for k in a:
		if str(a[k]) != str(b.get(k, "")):
			f2_faults.append("%s differs after rebuild %d" % [k, FreezeLog._redraws])
			print("Redraw check: %s DIFFERS (rebuild %d, %s; skipped this time: %s)" % [k, FreezeLog._redraws, str(get_meta("f2_label", "")), str(_f2_this)])
	_f2_keep_uphill()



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
	var old_rows := (plots.yard_rows as Array).filter(func(r): return isle_at(Vector2((float(r[0]) + float(r[1])) * 0.5, (float(r[2]) + float(r[3])) * 0.5)) != isle)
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
	var mine_r := (plots.yard_rows as Array).filter(func(r): return isle_at(Vector2((float(r[0]) + float(r[1])) * 0.5, (float(r[2]) + float(r[3])) * 0.5)) == isle)
	plots.wedges = mine_w + old_wedges                        # paving and yards elsewhere: exactly as the last plan left them
	plots.strips = (plots.strips as Array).filter(func(w): return isle_at(((w[0] as Vector2) + (w[1] as Vector2) + (w[2] as Vector2)) / 3.0) == isle) + old_strips
	plots.yard_rows = mine_r + old_rows
	for h in plots.houses:                                    # the kept ones are not stored plots: as they were
		if bool(h.get("near_keep", false)):
			h.erase("near_keep")
			h.erase("fixed_plot")
