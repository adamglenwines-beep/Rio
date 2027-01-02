@abstract
extends Node3D
## The field, lowest part (F3): what more than one of its files uses: the variables and constants they share, and the list of what a lower file asks of a higher one.
## The field (scripts/plot_field.gd, class PlotField) is one object in several files, each built on the one before, from this one up to plot_field.gd:
##   field_base       what they share (this file)
##   field_shore      breakwalls and boat ramps: where they fit, how they are drawn and built up, the Breakwall tool
##   field_harbour    the harbour: docks, piers and quays, where they fit and how they are drawn
##   field_boats      the towns' boats: where they lie, the fishing boats' day, the boatyard's book
##   field_routes     boats to other places: outposts, founding, exploring, routes, the trading ship
##   field_cards      the cards: of a house, a placed building, a carrier, the dock, a store house; the picker of functions
##   field_screens    the top bar, the panel of buttons, hints and words, the questions the game asks
##   field_live       the live goods: the ways carriers go, the plan of a town's day and its hours
##   field_daily      the rules of each day: families, needs, trade, building works, the day's end
##   field_ground     drawing: lanes, the paving before houses, the hill cut away, back yards, the bases of houses
##   field_piazzas    drawing: the piazzas
##   field_buildings  drawing: houses, building sites, placed buildings, yards
##   field_drawing    drawing: plans, previews, marks and views over the town, and what is drawn again after a change
##   field_walks      the walking map, what stands in the way on it, the heights people, lanes and floors are at, the water line
##   field_placing    placing things and taking them away; piazzas and their levels
##   field_plots      plots by the player's hand: asked for, changed, painted on, drawn; cottages
##   plot_field       the class itself: the town worked out anew, each picture, saving, the mouse and the keys, the lane being drawn
## So any of them may call any other as before, and from outside there is only PlotField.

static var hill := false                   # is there any relief (hillside or valley)? kept while the scene is reloaded
static var land := "flat"                  # flat / hill (the test hillside, v1.22) / valley (the fixed valley, v1.30)
const STEP_GRADE := 0.2                     # a lane steeper than this (metres up per metre along) is built as steps
var plots := Plots.new()
var reload := Callable()                    # supplied by main.gd: rebuild the scene (the ground changes with `hill`)
var after_refresh := Callable()             # supplied by main.gd: called when the town has been worked out again (ground cover)
var lane_ys := []                           # per lane: the height of its surface at each sample (PackedFloat32Array)
var lane_tilt := {}                         # R2: a lane that comes up to a ramp's foot on sloping ground lies aslant there: its number -> metres up for each metre towards its normal, at each sample
var lane_slid := {}                         # KA3: short lanes that go on down on the paving they come to (LaneHeights._side_lane): there their own floor is drawn over it
var edge_memo := [{}, {}]                   # KA3: the edges of what is walked on, for the record that is and the one before it (Meets.edges)
var lanes_behind := false                   # R2 (try 3): a lane was drawn or deleted and the redraw has not laid the lanes anew yet: what is known of them does not belong to the list of them
var base_kit := Node3D.new()                # the kit pieces under hillside houses (v1.42)
var step_kit := Node3D.new()                # the kit pieces of the doorsteps and landings
var door_steps := DoorStepsView.new()        # X1, X2: the ways up to the doors, and who walks on them
var trees: IslandTrees = null               # A3: set by main.gd: the trees, which plant date palms by this town's piazzas
var _dbg := []                              # where cellar doors and steps went (printed with --timing)
static var CUT_HALF := 140.0             # 140 on the test grounds; the island sets its own half-width (main.gd)
var mats := {}
var cam: Camera3D
var tool := "draw"                          # draw / delete
var drawing := []                           # the points clicked so far (Vector2)
var show_houses := true
var lanes_mi := MeshInstance3D.new()
var yards_mi := MeshInstance3D.new()
var plots_mi := MeshInstance3D.new()
var preview_mi := MeshInstance3D.new()
var preview_mat := StandardMaterial3D.new()
var ghost_mat: StandardMaterial3D                  # issue 14: the Build tool's ghost, seen through houses and roofs
var flat_mat := StandardMaterial3D.new()
var draw_btn: Button
var delete_btn: Button
var use_btn: Button
var note := ""                               # what the last click with the use tool did
var view_btn: Button
var use_counts := {}                        # how many plots have each use (v1.29)
var view := "houses"                        # houses / plots / uses
var dress_mi := MeshInstance3D.new()          # shop awnings and signs (v1.29)
var life_mi := MeshInstance3D.new()           # things in the yards built in code: pots, jars, washing (v1.32)
var life_props := Node3D.new()                # and the ones from the prop kit
var _empty := []                             # the planned plots not built yet, while the town grows
var empty_mi := MeshInstance3D.new()          # their outlines on the ground
var _replanned := true                       # did the last refresh work the plan out afresh?
var households := Households.new()           # the household rules (v1.52); they remember each family's level
var services := []                           # buildings that serve needs: {"kind", "at": Vector2, "y"} (placed from G2 on)
var hh := {}                                 # the households in a few numbers (Households.summary), when they are on
var services_node := Node3D.new()            # what the services look like (v1.53)
var springs_mi := MeshInstance3D.new()       # the springs: blue rings on the ground (a map layer: hidden with no tool in hand)
var stonework_mi := MeshInstance3D.new()     # N25: the plain buildings' bases, pads and footings: always drawn
var reach_mi := MeshInstance3D.new()         # the reach view: markers over the houses
var last_fams := []                          # the families as last worked out, for rent and goals (v1.60)
var brush_use := "fishing"                   # what the function brush gives (A4)
var _brush_set := 0                          # houses changed and skipped by the stroke under way
var _brush_skip := {}
var _brush_why := ""
var well_looks := {}                         # the look each town's well is drawn at (W1)
var place_kind := "fountain"                 # what the place tool puts down
var reach_view := "off"                      # off / all / one need
var reach_note := ""                         # how many families have each need in reach
var place_btn: Button
var reach_btn: Button
var _sites_due := false                      # W1: the day has ended: the harbour sites get theirs once the houses have had theirs
var _sites_said := ""                       # W1: ... and what there is to tell of it
var home_short := {}                         # G7: town id -> why the next family cannot be housed (materials)
var upgrade_short := {}                      # G7: town id -> why a family ready to move up is waiting
var approval_by := {}                        # G6: town id -> Approval.score() result
var _usable := []                            # the plan without the plots a service stands on
var trade := {}                              # the game (v1.59): what Trades.work made of the town (who is fed, jobs, boats, stalls); F1: every town's day put together
var trade_by := {}                           # F1: town id -> that town's own day (Trades.work is run town by town)
var fams_by := {}                            # F1: town id -> its families, as the household rules last saw them
var town_sum := {}                           # F1: town id -> that town in a few numbers (Households.summary)
var house_town := {}                         # F1: house id -> the town it belongs to
var _cam_town := -1                          # F1: the town last found under the camera
var fam_by_house := {}                       # house id -> its families, as the household rules last saw them
var _shore := {}                             # house id -> metres to the sea (worked out once per plan)
var boats_node := Node3D.new()               # the fishing families' boats
var sites_node := Node3D.new()               # building sites: new houses going up in stages (C1)
var sites := []                              # {"id", "key", "t", "top", "root", "walls", "poles", "rafters"}
var _built := {}                             # house ids that have been drawn once (they do not go up in stages again)
var _stage_new := false                      # v1.275: houses drawn for the first time now go up in stages
var _arrive_refresh := false                 # true while the town is re-planned because a family arrived
var float_boat := Callable()                 # supplied by main.gd: (node) makes a boat ride the sea
var _arrivals := {}                          # the game (v1.58): families due to arrive at the next refresh, {town id: families}
var brush_add := true                        # the approve brush: approve, or take back
var approve_btn: Button
var brush_btn: Button
var more_btn: Button
var more_box: VBoxContainer                  # the test tools, folded away
var picked = null                            # the house whose function is being chosen (v1.57): its front middle, or null
var boxes_btn: Button
var game_ui: GameUI                          # the game's screen (U1): top bar, tool bar, goal card
var _hover := Vector2.ZERO
var _hover_ok := false
## v1.274: the town's rules are worked out at once; what is drawn from them follows over the next frames, one step at a
## time, so the picture keeps moving. A new refresh takes the place of what is still waiting.
static var spread := false                # main.gd turns it on for play; scripted tests draw everything at once
var _steps := []                          # what is waiting: [what to do, the freeze log's name for it]
var give_way := Callable()               # V3: set by main.gd: the plants in the way of what is new go at once (GroundCover.give_way)
var after_parts: Array = []               # after_refresh in pieces, set by main.gd
const Pace := preload("res://scripts/pace.gd")
var pace := Pace.new()                    # V3: a step that takes long is cut up over several frames
var _step_runs := false
var _laid := []                             # the lane just finished, shown as it was drawn until the real one is there (_draw_preview)
var _behind := false                        # N5c: something new stands in the picture already, and the town has still to be worked out for it (refresh_soon)
var _step_on := []                        # V3: the step that has been begun and not finished ([] = none); it stays first in _steps until it is done
var _frames_up := 0
var _runs := {}                             # W2: ramp's spot -> its paved run, joined or not (_ramp_run); emptied with _joins
## RC5: the card of a carrier: who it is, "carrying 1 of 1", from where and to where. It stays beside the carrier as it
## walks, changes when it turns for home, and closes when it is back.
var carrier_open := {}                       # {"tid", "carrier"} while such a card is open
## RC4: can a cart go from a to b: a lane all the way with no steps on it?
var _cart_ways := {}
var _outpost_ab := {}                   # the camp's place as text -> [dock end, landing]
var show_courses := false
var fleet_plan := {}                    # UI6: the new town the dock card is planning: where, what to take, which boats (found_fleet.gd); nothing has left yet
var sea_from := -1                      # UI6: only while found_fleet.gd asks or places a well: the town whose boats bring what it needs
var spring_pick: SpringPick = null      # UI6: the bar and the signs while a spring is being chosen (tool "spring")
static var harbour := {}                     # data/harbour.json (B1)
var walls_laid := {}                        # S4: a breakwall in stone -> [its parts, its corners]
var ramps_laid := {}                        # W2: a ramp's stonework: its spot -> [what it was laid for, its parts at the origin]
static var _flags := {}
var berths_on := true                          # H2: Test tools / --noberths
var dock_pick := ""                                          # UI1: the line picked on the dock card's page (Routes.key_of, or a boat's)
var dock_boat := ""                                          # UI5: the line picked on its Boats page
var dock_one := ""                                           # UI5: which of that line's boats was clicked on the chart
var dock_isle := ""                                          # UI5: the island picked to be explored
var order_pick := {"town": -1, "kind": "gozzo", "n": 1}      # UI5: what the box "Order a boat" is about to order
var store_side := {}                                         # UI4: the box open beside the store house's card
var dock_box := ""                                           # UI1: the box open over the dock card ("" / "new" a new route / "order" a boat / "here" the dock itself)
var dock_tab := "routes"                                     # K3: which page of the dock's panel shows: boats / routes / found
## Follow-on B: every well's piazza gets its outline from the ground (kept with the well, so it is
## saved); worked out again when its size changes. Ground before levelling (height_raw).
## P1: the piazza model for this well, or {} (data/piazza_models.json; off unless switched on).
static var piazza_models := {}
var edit_drag := -1                      # the corner being dragged (-1 = none)
var edit_ghost := []                     # the outline under the mouse while dragging
var edit_ghost_why := ""                 # why it may not be so ("" = it may)
var edit_last_ok := []                   # the last outline of this drag that may be kept
var _walk_seen := 0                         # _walk_marks() when the walking map was made
var _walk_held := 0                         # > 0: somebody asks for a whole list of ways, and nothing changes meanwhile: the marks are looked at once for all of them
var _land_ways := {}                        # carts plan D3: the ways by land found on the walking map
var pz_keep := false                           # B5: the note holds the last answer until the next click
var pz_pts: Array = []                       # the corners clicked so far: none, the first corner, or one whole side
var pier_pts: Array = []                      # the first click of a pier being drawn (where it starts), or none
var pier_keep := false                        # the note holds the last answer until the next click
var _pier_sig := "-"                          # which piers the sea lanes were last told about
var press_house = null                     # O2: the house under the pointer while an olive press is placed: [the house, why not ("" = it may)]
var _ghost := {}                            # issue 14: {"kind", "at", "turn", "why", "hover"} for the place tool's preview
var courses_btn: Button
var track_view: TrackView                   # plan T3: a tracked good's marks and lines
var feast: FeastView                         # FEAST1: the evening on which lights are set on the water
var one_day: OneDayView                      # DAY1: the camera that goes with somebody, and the line that says what they do
var place_help: PlaceHelp                    # PL1: levels, arrows and visits while placing
var dry_payer := -1                          # PL1: the town that would pay for the building in hand (-1: it did not come to that)
var dry_footing := 0                         # PL1: the stone more it would take for a footing in the water
var dry_way := Vector2.ZERO                  # PL1: which way a harbour building in hand would run
var deliver_view: DeliverView               # O12: "Deliver to" on the map
var finds_view: FindsView                   # EXPLORE1: the small finds
var helm: Helm                              # EXPLORE1: a boat steered by points on the water
var who_pills: WhoPills                     # O12: who may carry, beside each arrow
var live_view: LiveView                     # L5
var anglers: AnglerShow                     # N1
var movers: MoversView                      # follow-on D: placeholder movers (Menu: Movers)
static var keep_heights := false         # on once the town is drawn (not while the land itself is being built)
static var _heights := {}
## The fixed valley (v1.30): a stream valley running down to the sea (the sea is to the south,
## at height 0). A winding valley floor that climbs inland, sides that steepen into ridges,
## farm terraces cut into the upper slopes, and cliffs where the ridges meet the sea; the
## valley mouth runs down to a small beach. Every number is in plots.json -> valley.
static var V := {}
## v1.278: what somebody walking stands on at a spot: the lane, a courtyard, a boat ramp and its landing, a dock or a
## pier, else the ground. G1: and a flight of steps, tread by tread as it is drawn: from a levelled piazza, on to a quay, or in a lane.
## G5: and a breakwall, with its slope down to the land.
## `walk_steps` then says whether the spot last asked about is on steps.
var walk_steps := false
var _led_near := {}                          # O11: a way of _land_ways that was led round a house -> the ground that was looked at for it
var _way_ends := {}                          # LD1: a way of _land_ways -> the very ends it was found for
var _way_unsure := {}                        # and of those that came with the save and nobody has asked for yet (KeptWays)
var _way_cache := {}                         # T5: effort between two spots, found once and shared by every food
var live_parking := {}                      # L3: house id -> where its boat parks today {"kind", "at", "eff", "row", "hours"}
var _live_sig := ""
var lane_stone := LaneStone.new()            # S2
var _cot_sig := {}                       # cistern -> what the last look for spots round it was worked out for
var _ray := []                              # R1: the line of sight through the pointer: [from, which way]
var wall_pts := []                          # L4: the corners of the breakwall being drawn
var wall_bent := []                         # BW1: is the stretch from each to the next one a curve
var wall_why := ""                          # L4: why the wall as drawn may not be built ("" = it may)
var wall_tint := []                         # W1: squares of water the wall being drawn would make calmer: [[centre, band]]
var plotdraw_btn: Button                    # plot drawing: the switch "Draw plots: on / off"
var ask_preview := {}                       # P1: the stretch the drag would ask for: {"pts", "side"}
## Carts plan D1 (v1.194): the Cart road tool. `cart_mode` = the Roads tool is drawing a cart road.
var cart_mode := false
# ---------------------------------------------------------------- plot drawing (D1 to D5, 16 Dec 2026)
## The tool "zone" (the plot button with the switch "Draw plots" on): points clicked round a piece of ground,
## snapped to lane edges, piazza edges and house corners; the tick cuts the shape to the free ground and the
## game's planner fills it. Rules and state in plot_draw.gd (class PlotDraw); the buttons are game_ui.gd's.
var zd_fill_mi: MeshInstance3D
var zd_hover := {}                       # the snapped point under the mouse ({} = none)
var zd_drag := -1                        # the dot being pulled (-1 = none)
## A9 (v1.346): the round buttons beside a shape being drawn never take a click that was meant for the next point. They come with the third
## point, stand on the side where the shape is already drawn (the next point goes beyond the line from the last point to the first), clear of
## its lines and never put under the pointer, and stay there; and for a moment after they come or move, a click there is a click on the ground.
var _zd_spot_shown := Vector2(-1e5, -1e5)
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
var walls_walk := 0                      # K7: Terraces.mark() when the town was last worked out: part of the walking map's key (over open ground people go round a wall)
var _walk_due := Terraces.some           # it is another one now, and somebody may walk there
var walls_near := 0                      # K7: goes up when a terrace wall comes or goes right beside the town (on_new_ground): part of every key of what is drawn there
var _f2_checking := false
var f2_faults := []                      # the redraw check's differences
var _f2_no := 0                          # rebuilds so far
var _ways_open := false                 # ways_missing: track_way only writes down what it is asked for
var _ways_wanted := []


# ---------------------------------------------------------------- what a lower file asks of a higher one (each has its body there)

@abstract func window_facts_all() -> void
@abstract func refresh(replan := true, by_parts := false) -> void
@abstract func refresh_soon(replan := false) -> void
@abstract func _life_step() -> void
@abstract func soon() -> bool
@abstract func show_now(s: Dictionary) -> void
@abstract func walk_facts() -> Dictionary
@abstract func _walk_marks() -> int
@abstract func walk_map(on: Households = null) -> Households
@abstract func _lanes_open() -> int
@abstract func ramp_joins() -> Dictionary
@abstract func meets() -> RefCounted
@abstract func outlines() -> RefCounted
@abstract func roads() -> RefCounted
@abstract func ramp_join_at(at: Vector2, dir: Vector2, own := {}, only_flat := false) -> Dictionary
@abstract func feet() -> FootWays
@abstract func stand_y(p: Vector2) -> float
@abstract func spots_stale() -> Array
@abstract func pad_stairs(s: Dictionary) -> Array
@abstract func water_marks_now() -> Array
@abstract func cistern_houses(s: Dictionary) -> Array
@abstract func house_capped(id: String, level: int) -> bool
@abstract func capped_words(id: String) -> String
@abstract func town_cobble(s: Dictionary) -> Material
@abstract func _draw_slip(root: Node3D, s: Dictionary, SL: Dictionary) -> void
@abstract func _carry_place(key: String, _tid: int) -> String
@abstract func shop_front_for(h: Dictionary, sv: Dictionary, used: Dictionary) -> Dictionary
@abstract func owner_town(at: Vector2, with_sites := false) -> int
@abstract func _follow_camera() -> void
@abstract func site_connected(s: Dictionary) -> bool
@abstract func town_mules(tid: int) -> int
@abstract func job_of(hid: String) -> String
@abstract func jobless_homes(tid: int) -> Array
@abstract func breakwalls() -> BreakwallWay
@abstract func wall_side(pts: PackedVector2Array) -> float
@abstract func fishing_day() -> FishingDay
@abstract func boat_ways() -> BoatWays
@abstract func _fishing_boat(key: String, sp: Dictionary, hid: String, big: bool, night: bool, hull: Array, pick: int) -> Node3D
@abstract func town_names() -> Dictionary
@abstract func town_stores(tid: int) -> Array
@abstract func store_name(tid: int, key: String, none: String) -> String
@abstract func house_stone(h: Dictionary) -> String
@abstract func approve_upgrade(id: String) -> String
@abstract func approve_all_upgrades(tid: int) -> int
@abstract func ready_houses(tid: int) -> Array
@abstract func _draw_ready_marks() -> void
@abstract func level_heights(at: Vector2) -> Array
@abstract func level_cost(at: Vector2, y := NAN) -> int
@abstract func sync_pads() -> void
@abstract func piazza_entrances(s: Dictionary) -> Array
@abstract func entrance_lead(p: Vector2, cart: bool) -> Dictionary
@abstract func enlarge_piazza(s: Dictionary) -> String
@abstract func nudge_piazza(s: Dictionary, up: bool) -> String
@abstract func upgrade_cost_in(tid: int, level: int) -> Dictionary
@abstract func town_clay(tid: int) -> Dictionary
@abstract func edit_picked() -> Array
@abstract func house_under(pos: Vector2)
@abstract func plot_town(h: Dictionary, wells := []) -> int
@abstract func track_way(a: Vector2, b: Vector2) -> PackedVector2Array
@abstract func live_replan(tid: int) -> void
@abstract func live_spot(key: String, T: Dictionary)
@abstract func haul_spot(tid: int) -> Vector2
@abstract func land_effort_between(a: int, b: int) -> float
@abstract func no_land_way(a: Vector2, b: Vector2) -> bool
@abstract func route_end(tid: int, store_key := "") -> Vector2
@abstract func land_way_between(from_t: int, to_t: int, from_store := "", to_store := "") -> Dictionary
@abstract func town_has_carts(tid: int) -> bool
@abstract func land_who(from_t: int, to_t: int, good: String, from_store := "", to_store := "") -> String
@abstract func town_has_mules(tid: int) -> bool
@abstract func trade_ship_way(tid: int) -> Dictionary
@abstract func day_phase() -> float
@abstract func fish_hours() -> Dictionary
@abstract func boat_hours(boat: Node3D, S0: Dictionary, ways := true) -> Dictionary
@abstract func _site_for(id: String)
@abstract func town_counts(tid: int) -> Dictionary
@abstract func take_perk(tid: int, id: String) -> String
@abstract func town_kinds(tid: int) -> Dictionary
@abstract func springs() -> Array
@abstract func place_service(kind: String, at: Vector2, take_plots := false, dry := false) -> String
@abstract func second_town(at: Vector2) -> Dictionary
@abstract func _save_services() -> void
@abstract func _service_km() -> Dictionary
@abstract func remove_service(at: Vector2, that := {}) -> bool
@abstract func ask_remove(at: Vector2, that := {}, after := Callable()) -> bool
@abstract func piazzetta_plan(poly: PackedVector2Array) -> Dictionary
@abstract func _floor_mat(lvl: int, apron: bool, kind := "", tread := false, s: Dictionary = {}) -> ShaderMaterial
@abstract func _lane_floor(lvl: int, s: Dictionary) -> ShaderMaterial
@abstract func _ground_drawn(p: Vector2) -> float
@abstract func cut_at(p: Vector2) -> bool
@abstract func services_changed() -> void
@abstract func finish_rules() -> void
@abstract func rules_due() -> bool
@abstract func town_behind() -> bool
@abstract func _draw_reach() -> void
@abstract func _v3(p: Vector2, y := 0.0) -> Vector3
@abstract func _g3(p: Vector2, dy := 0.0) -> Vector3
@abstract func lane_y_at(p: Vector2) -> float
@abstract func _pave_y(p: Vector2) -> float
@abstract func _ground_y(p: Vector2) -> float
@abstract func _draw_trade_props() -> void
@abstract func presses() -> PressYard
@abstract func calm_at(q: Vector2) -> String
@abstract func calm_share(q: Vector2, more := PackedVector2Array()) -> float
@abstract func town_calm(tid: int) -> String
@abstract func wall_calm(s: Dictionary) -> String
@abstract func _live_marks(F: Dictionary, tid: int, key := "fish") -> void
@abstract func gatherers(tid: int) -> Array
@abstract func way_wanted(a: Vector2, b: Vector2, cart: bool) -> Array
@abstract func way_ahead(a: Vector2, b: Vector2, breathe: Callable) -> void
@abstract func ways_missing(who: Callable) -> Array
@abstract func when_known(id: String, who: Callable, then: Callable) -> void
@abstract func ask_ways(id: String, ways: Array, then: Callable) -> void
@abstract func late(a: Vector2, b: Vector2) -> bool
@abstract func click_ways(held := false) -> bool
@abstract func looking_for_ways() -> bool
@abstract func look_on() -> void
@abstract func shade_ahead() -> void
@abstract func crowded(waited := 0) -> bool
@abstract func hungry(who: String) -> void
@abstract func purse(want: float) -> float
@abstract func live_hour() -> float
@abstract func angling() -> Angling
@abstract func works_spot(tid: int) -> Vector2
@abstract func begin_site(placed: Dictionary) -> String
@abstract func harbour_sites() -> HarbourSiteView
@abstract func services_still() -> Array
@abstract func pads_still() -> Array
@abstract func site_foot(s: Dictionary) -> Vector2
@abstract func site_list(tid := -1) -> Array
@abstract func _lane_heights() -> void
@abstract func plan_stale() -> bool
@abstract func new_game() -> void
@abstract func _lane_runs(E: Dictionary, _others: int) -> void
@abstract func _on_pad(p: Vector2) -> bool
@abstract func _pad_at(p: Vector2) -> float
@abstract func _rows_from(p: Vector2) -> float
@abstract func set_view(v: String) -> void
@abstract func _view_labels() -> void
@abstract func repaint() -> void
@abstract func cottages_of(s: Dictionary) -> Array
@abstract func _dot(mb: MeshBuilder, p: Vector2, r: float, col: Color) -> void
@abstract func _draw_preview() -> void
@abstract func _back_words(s: Dictionary) -> String
@abstract func finish_path() -> void
@abstract func route_round(pts: Array, closed := false) -> Dictionary
@abstract func _path_len(pts: Array) -> float
@abstract func cart_refusal(so_far: Array, to: Vector2) -> String
@abstract func set_cart_mode(v: bool) -> void
@abstract func _route_why(r: Dictionary) -> String
@abstract func undo_point() -> void
@abstract func set_tool(t: String) -> void
@abstract func load_example(name: String) -> void
@abstract func tool_hint() -> String
@abstract func _status() -> void
@abstract func zd_on() -> bool
@abstract func _zd_ppm(at: Vector2) -> float
@abstract func _zd_key() -> String
@abstract func zd_rings() -> Array
@abstract func zd_obstacles() -> Array
@abstract func _zd_dots() -> Array
@abstract func zd_plan_again() -> void
@abstract func zd_switch(want_on: bool) -> void
@abstract func house_bare(h: Dictionary) -> bool
@abstract func look_stone(h: Dictionary) -> String
@abstract func _draw_edit() -> void
@abstract func _paving_mat(lvl: int, apron: bool) -> ShaderMaterial
@abstract func _floor_tracks(m: ShaderMaterial, s: Dictionary) -> void
@abstract func floor_tracks_refresh() -> void
@abstract func fronts_sig(finished := 1) -> int
@abstract func apron_y(p: Vector2) -> float
@abstract func _cut_pads(me: int) -> bool
@abstract func pot_slots(at: Vector2) -> Dictionary
@abstract func _breath() -> bool
@abstract func _f2_skip(step: String, key: String) -> bool
@abstract func _f2_key_uphill(all := true) -> String
@abstract func _f2_key_buildings() -> String
@abstract func old_town() -> bool
@abstract func finish_steps() -> void
@abstract func town_on_map(at: Vector2, with_sites := false, hks = null) -> int
@abstract func _drop_plots(list: Array, gone: Dictionary, count: bool) -> Array
@abstract func pad_of(at: Vector2, y: float, sh := PackedVector2Array()) -> Dictionary
@abstract func _drop_cottages(s: Dictionary) -> void
@abstract func _ground_under(pos: Vector2) -> bool
@abstract func sea_path(a: Vector2, b: Vector2) -> PackedVector2Array
@abstract func boat_ends() -> Array
@abstract func charted_at(at: Vector2) -> bool
@abstract func _moored_colours(model: String, e: Dictionary, nth: int) -> Dictionary
@abstract func _show_cargo(boat: Node3D, model: String, cargo: Dictionary, fishes := false) -> void
@abstract func _dock_of(tid: int)
@abstract func _house_of(hid: String) -> String
@abstract func carry_for(tid: int, svs: Array) -> Dictionary
@abstract func _quarried(b: Dictionary, at: Vector2, n: int) -> Dictionary
@abstract func day_hour() -> float
@abstract func _by_parts() -> bool
@abstract func _rules_wait() -> bool
@abstract func _only_ground() -> bool
@abstract func shown() -> Dictionary
@abstract func show_town(tid: int, jump := false) -> void
@abstract func track_trip_words(at: Vector2, here: String) -> PackedStringArray
@abstract func route_lines(r: Dictionary, names: Dictionary) -> String
@abstract func wood_lines() -> String
@abstract func fish_lines() -> String
@abstract func good_lines(good: String) -> String
@abstract func _button(parent: Control, text: String, tip: String, action: Callable) -> Button
@abstract func _open_sea(s: Dictionary, berth: Vector2, dir: Vector2) -> Vector2
@abstract func _pier_block_polys() -> Array
@abstract func _sync_pier_blocks() -> void
@abstract func moorings() -> Mooring
@abstract func quays() -> QuayTool
@abstract func ramps() -> RampTool
@abstract func site_busy(p: Vector2) -> String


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
	return S.has("door") and not S.has("sit") and not bool(S.get("shore", false)) and not S.has("near_kind") \
		and not Towns.is_well(kind) and not Towns.is_stall(kind) and not Towns.fronts(kind)


## Half its width and half its depth (a small thing on a pad: the pad).
static func svc_half(kind: String) -> Array:
	var S: Dictionary = Households.cfg.services.get(kind, {})
	return S.half if S.has("half") else [float(Households.cfg.services.pad), float(Households.cfg.services.pad)]


## R8: how far a placed thing is turned about the upright (radians), or NAN when it stands square to the map
## (no lane beside it). `face` = the turn the game chose so its door looks at the lane; `turn` = quarter turns by hand.
static func svc_yaw(s: Dictionary) -> float:
	return float(s.face) + int(s.get("turn", 0)) * PI * 0.5 if s.has("face") else NAN


## A footprint turned to any angle: the corner (lx, lz) of the model goes to lx * (cos, -sin) + lz * (sin, cos).
static func turned_rect(at: Vector2, hx: float, hz: float, yaw: float) -> Array:
	var ux := Vector2(cos(yaw), -sin(yaw))
	var uz := Vector2(sin(yaw), cos(yaw))
	return [at - ux * hx - uz * hz, at + ux * hx - uz * hz, at + ux * hx + uz * hz, at - ux * hx + uz * hz]


## The ground a placed thing stands on or keeps clear, as it stands (turned or not).
static func service_shape(s: Dictionary, extra := 0.0) -> Array:
	if Stands.has(s):                                         # N26: with the terrace it stands on
		return Stands.shape(s, extra)
	return service_solid(s, extra)


## N26: the building alone, without the terrace it stands on: what one cannot walk through.
static func service_solid(s: Dictionary, extra := 0.0) -> Array:
	if str(s.kind) == "dockhouse" and s.has("dir"):           # H3: its own footprint, out from where it joins
		return dockhouse_rect(s, extra)
	if s.has("pools"):                                        # O14: salt pans (all of it: service_shapes)
		return SaltPans.hull_of(s, extra)
	if str(s.kind) == "quay":                                 # Q1: (its whole outline: service_shapes)
		return service_square(s.pts[0], extra)
	if str(s.kind) == "pier":                                 # plan H1: a drawn pier keeps only its start on the shore clear
		return service_square(s.at, extra)
	if str(s.kind) == "slipway" and s.has("dir") and float(s.get("out", 0.0)) > 0.0:   # KA5: from the water's edge out to its top
		var r := float(Households.cfg.services.pad) + extra
		var d: Vector2 = (s.dir as Vector2).normalized()
		var foot: Vector2 = (s.at as Vector2) - d * (float(s.out) + r)
		var side := d.orthogonal() * r
		return [foot - side, foot + side, (s.at as Vector2) + d * r + side, (s.at as Vector2) + d * r - side]
	if s.has("face"):
		var hf := svc_half(str(s.kind))
		return turned_rect(s.at, float(hf[0]) + extra, float(hf[1]) + extra, svc_yaw(s))
	return service_keep(str(s.kind), s.at, extra, int(s.get("turn", 0)))


## Q1: the same as one or more shapes: a quay's outline has bays in it, so it comes in pieces.
static func service_shapes(s: Dictionary, extra := 0.0) -> Array:
	if str(s.kind) == "quay" and s.has("poly"):
		return Quay.parts(s.poly, extra)
	if s.has("pools"):                                        # O14
		return SaltPans.shapes_of(s, extra)
	if not (s.get("land", []) as Array).is_empty():           # G5: the slope from the land up to a breakwall
		return [service_shape(s, extra), s.land]
	if s.has("own_plot"):                                     # YARD1: with all its plot
		return [service_shape(s, extra)] + Geometry2D.decompose_polygon_in_convex(s.own_plot.poly).map(func(q): return Array(q))
	return [service_shape(s, extra)]


static func harbour_cfg() -> Dictionary:
	if harbour.is_empty():
		harbour = JSON.parse_string(FileAccess.get_file_as_string("res://data/harbour.json"))
	return harbour


## True if the game was started with this flag (after "--").
static func flag(name: String) -> bool:
	if not _flags.has(name):
		_flags[name] = OS.get_cmdline_user_args().has(name)
	return _flags[name]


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


## M1: how much later than the first the nth route boat of the day sails, as a part of the day.
static func _route_late(nth: int) -> float:
	var L: Dictionary = HarbourMaster.cfg.sailing
	return float(L.late) * (nth % int(L.late_boats))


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


static func piazza_model(s: Dictionary) -> Dictionary:
	if piazza_models.is_empty():
		piazza_models = JSON.parse_string(FileAccess.get_file_as_string("res://data/piazza_models.json"))
		if Lands.other():
			piazza_models["models"] = []                       # CT1: Cala's piazza is not in this land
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


## A name for a house that stays the same while the town grows: where it stands.
static func house_id(h: Dictionary) -> String:
	if h.has("pid"):                                           # R1: a stored plot's own id
		return str(h.pid)
	return "%.1f,%.1f" % [(h.m as Vector2).x, (h.m as Vector2).y]


## Issue 14: can this kind be turned by hand (Shift + wheel since DEMO-ROTATE; was R / T)? Whole buildings that do not face something by rule.
static func can_turn(kind: String) -> bool:
	var S: Dictionary = Households.cfg.services.get(kind, {})
	if faces_lane(kind):                                       # R8: every building that faces a lane can be turned by hand too
		return true
	return S.has("half") and not S.has("sit") and not bool(S.get("shore", false)) and not S.has("near_kind") and not Towns.is_well(kind) and not bool(S.get("own_base", false))


## R8: the way a building's door looks on the map when it is turned `yaw` about the upright.
static func door_dir(kind: String, yaw: float) -> Vector2:
	var d: Array = Households.cfg.services.get(kind, {}).get("door", [0, 1])
	return Vector2(cos(yaw), -sin(yaw)) * float(d[0]) + Vector2(sin(yaw), cos(yaw)) * float(d[1])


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


## Is a wall's start there on the shore? ground(x, z) = the land as it is, or (height_raw) as it would be with nothing built on it.
static func wall_ashore(at: Vector2, ground: Callable) -> bool:
	return float(ground.call(at.x, at.y)) > -0.6 or range(8).any(func(k):
		var q := at + Vector2.from_angle(TAU * k / 8.0) * float(Breakwall.cfg.shore_m)
		return float(ground.call(q.x, q.y)) > 0.0)


## Height of the ground at a spot. Flat ground is 0 everywhere.
static func height(x: float, z: float) -> float:
	var g := height_raw(x, z)
	return g if Levelling.pads.is_empty() else Levelling.apply(x, z, g)   # L1: a levelled piazza is flat


## The same height, worked out afresh: for work that runs on several processors at once (Households._ask_ahead). height() writes down every spot it is
## asked for, and two that write at the same moment break the game's memory: it closed by itself (since v1.394, found 26 Dec 2026).
static func height_afresh(x: float, z: float) -> float:
	var g := valley_height(x, z) if hill and (land == "valley" or land == "island") else height_raw(x, z)
	return g if Levelling.pads.is_empty() else Levelling.apply(x, z, g)


## The ground as the land made it, before any levelling (L1).
static func height_raw(x: float, z: float) -> float:
	if not hill:
		return 0.0
	if land == "valley" or land == "island":
		if Terraces.some and land == "island":               # K7: on a terrace the player built (never written down, so that nothing has to be forgotten when a wall comes or goes)
			var up := Terraces.ground(x, z)
			if not is_nan(up):
				return up
		if not keep_heights:
			return bare_height(x, z)
		var at := Vector2(x, z)                              # v1.274: the land never moves: a spot asked before is remembered
		if at.x != x or at.y != z:                           # (a number finer than the list can hold: worked out as it is)
			return bare_height(x, z)
		var was = _heights.get(at)
		if was != null:
			return was
		if _heights.size() > 300000:
			_heights.clear()
		var y := bare_height(x, z)
		_heights[at] = y
		return y
	var t := maxf(0.0, 30.0 - z)                 # rises to the north (towards -z), steeper the further up
	var rise := 0.0022 * t * t if t < 90.0 else 0.0022 * 8100.0 + 0.396 * (t - 90.0)
	var ax := absf(x)                            # and to both sides, so the middle is a shallow valley
	var side := 0.0020 * ax * ax if ax < 80.0 else 0.0020 * 6400.0 + 0.32 * (ax - 80.0)
	return rise + side


static func valley_height(x: float, z: float) -> float:
	if Terraces.some and land == "island":
		var up := Terraces.ground(x, z)
		if not is_nan(up):
			return up
	return bare_height(x, z)


## The same without the walls the player built (K7): the land as it always was. What grows and lies on the hill is strewn over this one, so that a wall
## moves nothing anywhere else.
static func bare_height(x: float, z: float) -> float:
	var p := valley_parts(x, z)
	return terraced(p.x, p.y) * p.z - (1.0 - p.z) * float(V.sea_depth)


## The valley in its parts: x = the smooth height before terraces, y = how much the ground is
## terraced here (0 to 1), z = the coast (1 on land, falling to 0 out to sea, in ledges where
## the land is high). main.gd builds the ground from these so terrace walls come out crisp.
## (K7: the terraces the player builds are not in it: Terraces.spot says how full those are.)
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
