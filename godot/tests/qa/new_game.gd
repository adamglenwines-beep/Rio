extends "res://tests/qa/stories.gd"
## A3 (v1.342): New game starts clean. Plays a town that uses every tool (the scripted game for some weeks, then by hand what that game does
## not do: drawn plots, ground cleared and plots joined with Change plots, a cistern with cottages, a quay, a pier, a breakwall, half drawn
## things, open windows), starts a new game, and compares everything the game remembers and everything that is drawn with a first new game.
##   godot --headless --path godot -- --play --plotdraw --askplots --qa=res://tests/qa/new_game.gd [--days=40]
## What is looked at: every "static var" of every script, every variable of the field, its plots, its families and its screens, and every
## drawn thing. Variables that may stay as they are, with the reason, are in KEPT.

const KEPT := {
	"read from a file, or a model, material or empty holder made, when first needed": ["calm cfg", "gardens cfg", "calm _isles", "wakes _mesh", "comes_in cfg", "tar_net cfg", "tar_net C", "tar_net room", "tar_show file", "tar_show _cord", "tar_show _wood", "tar_show _rope", "tar_show _stick", "tar_catch _fish_mesh", "tar_catch _drop_mesh", "tar_catch _fish_look", "tar_catch _drop_look", "tar_catch _bags", "tar_catch _fps", "tar_catch _bag_mesh", "tar_catch _bag_look", "tar_catch rings", 
		"soft_foot cfg", "sand_edge hour", "soft_foot _mat", "soft_foot _yard_mat", "soft_foot _sums", "soft_foot _shapes", "soft_foot _chip_mat", "Field: soft_foot",    # (V10)
		"first_pass on", "first_pass _dot", "first_pass _pic", "first_pass _white", "first_pass _eye", "hidden_things _on", "hidden_things _houses", "hidden_things _eye",    # (HI1: the flag for the first painting, its picture, and where the camera stands: set anew before every picture)
		"sea_chart_rules cfg", "sea_chart_rules spots", "sea_chart_view allowed",    # (CHART1: numbers read from the file; whether this run may show the chart)
		"unknown_sea cfg", "unknown_sea w", "unknown_sea h", "unknown_sea _reach", "unknown_sea _rings", "unknown_sea version", "unknown_sea before", "sea_chart _veil", "sea_chart _veil_for", "SeaFog: _version", "SeaFog: _look", "SeaFog: _then",    # (FOG1: the numbers, how far the coasts lie, which never change; a number that goes up when something of the map is opened, and the pictures and timers that follow it)
		"hints cfg", "hints by_itself",    # (HELP1: the hints' data; whether this run is one that he opened himself)
		"lands cfg", "lands home",    # (CT1: the ground of this run; another one means that the program starts again)
		"decor cfg", "decor_view _parts", "decor_view _mats", "decor_view _red", "decor_view _own", "decor_view _lamps_of", "decor_view _lit_now",    # (DECO1: read from the file; the pieces' meshes and materials, made when first needed)
		"weathering _mats", "weathering _own",    # (BRUSH1: the paints of the placed buildings, made when first needed)
		"own_stairs cfg",    # (N5)
		"lie_off cfg", "lie_off asked", "lie_off spent", "lie_off no_room", "lighthouse _next", "lighthouse _for", "lighthouse_view cfg", "lighthouse_view _halo",    # (LH1: numbers from their files, the soft shine's picture; when who keeps a light was last looked at)
		"news cfg",    # (AHOY1)
		"why_go cfg", "first_cause cfg", "prod_facts held",    # (WHY2: words and numbers read from their files; how the Production screen asks for the stock)
		"one_day cfg", "one_day_roofs _faces",    # (DAY1: the words and numbers from the file; the faces of a building's model, made when first asked)
		"Sea: _w_dir", "Sea: _w_off", "Sea: _w_high", "Sea: _w_long", "Sea: _w_pace", "Sea: _w_from", "Sea: _w_sets", "Sea: _w_of", "Sea: _waves_told", "Sea: _calm_now",    # (FPS2: the waves of data/water.json written out for quick sums)
		"Movers: _holds", "Movers: _room_cart", "game: _alike", "look _dressed",    # (FPS2: how many figures there is room for; filled anew in every picture; the paints of the houses, by what they are made from)
		"HandCarts: _of", "HandCarts: _want", "HandCarts: _plans",    # (HC2: the drawn sack truck and its loads, made for the first one that is seen; filled anew in every picture)
		"kept_ways _rules",    # (LD1: what the rule files are known by)
		"step_laying _shaders", "step_laying cfg",    # (ST1)
		"stair_extras cfg", "stair_extras_view mats",    # (ST4: the numbers; the materials of the town, which stay)
		"breakwall _few", "field_harbour _planks", "Field: _planks",    # (BW1: a line in fewer pieces, kept under the line itself; the material of the planks)
		"suits cfg", "place_ground cfg", "place_ground off", "gap_fills looks", "gap_fills cfg", "gap_plants plants", "gap_plants _hay", "gap_view _pieces", "gap_view _soil", "own_plot cfg",    # (N14, N15, YARD1: the numbers, the vegetables' meshes, the things' meshes and the soil)
		"store_rules cfg", "place_rules cfg", "card_kit cfg", "card_kit _fonts", "card_kit _pics", "card_kit _marks", "pictures_ahead kept", "pictures_ahead _left", "pictures_ahead _now", "sign_font _done", "piazza_shape _springs", "piazza_shape _job", "piazza_shape _asked_ahead", "PiazzaShape: _springs", "PiazzaShape: _job", "PiazzaShape: _asked_ahead", "Ahead: _pictures", "home_facts _names",    # (UI1, UI3: words and colours, fonts, pictures)
		"dock_found _crate_pic", "found_facts _mix", "found_facts _mix_for",    # (UI6: a picture; the boats that carry a load, kept under everything they come from)
		"fertility cfg", "fertility picture", "fertility _salt", "fertility_view _rows", "Fertility: _mat", "Fertility: _set",    # (O13: the islands never change)
		"terraces cfg", "terraces turn", "terraces new_ground", "terraces _keep", "terraces _rocks", "terraces cells", "terraces may", "GroundCover: _isle_turn", "PlayerTerraces: _lines_set", "main_land _discs", "terrace_look _walls", "terrace_look _wall_mat", "terrace_look _vines", "terrace_look _shade", "terrace_look _leaf_mat", "terrace_look _shade_mat", "PlayerTerraces: last", "PlayerTerraces: _pace", 
		"salt_pans cfg", "salt_pans _bounds", "salt_pans _land", "salt_look _mats", "salt_look _made", "salt_look _week",    # (O14: numbers, the lines the pools lie along, what the land says, materials, meshes of works seen)
		"stands cfg", "on_quay cfg", "on_quay _offs", "house_floor _cfg", "site_ground _mat",
		"fault_report cfg", "fault_report delivered", "last_acts list",    # (FR1: its numbers, the switches as delivered, and what he did in the last ten minutes, a new game too)
		"sun_reach cfg", "sun_reach _sheet", "sun_reach _flat", "sun_reach _box", "sun_reach _twins",    # (V4)
		"shade_map cfg", "shade_map wanted", "shade_map _left", "shade_map _globals", "shade_map _copies", "shade_map _none", "shade_map _pot", "shade_map _made", "shade_map salt",    # (LIGHT2: numbers from the file, the button, the shaders' second copies)
		"cargo cfg", "harbour_site cfg", "kiln_smoke cfg", "dressing cfg", "fresh_start cfg", "carrying cfg",
		"island_trees _meshes", "lane_stone _foot_mat", "prop_kit data", "prop_kit pieces", "prop_kit _scenes", "prop_kit _mats", "prop_kit textured",
		"prop_kit _id", "prop_kit _meshes", "roof_tiles _tex_mean", "game: parallax_mats", "HillGrass: _pebble", "HillGrass: _pebble_mat", "Field: mats",
		"rope_toss cfg", "rope_toss _way", "toss_show parts", "toss_show _ways", "toss_show _coil", "toss_show _clip", "toss_show _sizes", "toss_show _corners",    # (T5: its numbers, the movement, the coil on the foredeck, which corners make a rope's triangles)
		"berthing cfg",    # (Y2)
		"RedFlags: _poles", "RedFlags: _cloths",    # (ROUGH1: the empty poles and cloths, made for the first rough day; whether one is drawn is asked with "drawn" below)
		"who_carries _names", "new_time _kept",    # (O11: "porter:0", "porter:1" ... written out once)
		"rod_pose cfg", "rod_pose clips", "rod_pose bones", "rod_pose rows", "rod_pose _rest", "rod_pose _fist", "angler_man _man", "angler_man _looks", "angler_man _cane", "angler_man _thread",
		"angler_man _cork", "angler_man _fishy", "angler_man _stick",    # (N1: the numbers, his movements, his meshes and clothes, the rod, the line, the cork, the fish and the forked stick)
		"terrace_laying _meshes", "terrace_laying _shader_",    # (N17: the walls' stones with their middles, and the shader that leaves out what is not laid)
		"sea_speed cfg",
		"sail_pace _on",    # (SAIL1: whether the game was started with --oldsailpace: the command line, not the town)
		"meets cfg", "steps_bank cfg", "steps_bank _stone_mat", "steps_bank _stones", "steps_bank _slabs",
		"quay_laying cfg", "quay_laying _shaders",    # (K-quay: its numbers, and the shaders that leave out what is not laid)
		"boat_ramp cfg", "boat_ramp _mats", "boat_ramp _rope", "boat_ramp _posts", "boat_ramp _laid", "boat_ramp last_tris", "rope_toss _loop", "ramp_winch _new",    # (Y6: its numbers, materials and the bollards, made when first needed)
		"GameUI: _parts_left", "GameUI: _more_parts",    # (FPS2: the bar's words still to be brought up to date, filled anew twice a second and empty again a few pictures later. Seen as a left over once, 30 Dec)
		"Field: _zd_ys_of",    # (PLOT1: what the ground is known by just now: worked out again for the new empty island. The heights kept under it, _zd_ys, must be gone, and are looked at here)
		"Field: _cam_t",    # (a small timer that runs by itself, 0 to 0.4 s: when the camera was last looked at. Seen as a left over 2 times in 60 clean starts, 26 Dec)
		"Lighthouses: _next", "Lighthouses: spent",    # (the same: 0 to 0.4 s until it looks again, and how long the last look took, 30 Dec)
		"Coming_0: pic", "Coming_1: pic", "Coming_2: pic", "Coming_3: pic",    # (COMING1: the picture of a hidden place in the row; it gets the right one before it is shown again)
		"Wakes: _look", "Field: _catch_t", "SitePiles: _wait",    # (the same: 0 to 0.5 s until they look again, 28 Dec)
		"place_sound cfg", "PlaceSounds: cfg", "PlaceSounds: rules", "PlaceSounds: held", "PlaceSounds: back", "PlaceSounds: still", "PlaceSounds: hands", "PlaceSounds: loops", "PlaceSounds: spots", "PlaceSounds: ringing",
		"PlaceSounds: us", "PlaceSounds: _pic", "PlaceSounds: _files",    # (SOUND1: its numbers and files; what is heard follows where one looks, by the real clock)
		"Music: quiet", "Music: at", "Music: sounding", "Music: held",    # (N12: the music runs by the real clock and is the player's, not the town's: a new game leaves it playing)
		"beach_haul cfg", "ramp_winch _still", "ramp_winch _turns", "ramp_winch _slip", "beach_haul_show parts", "beach_haul_show him", "beach_haul_show _logs", "beach_haul_show _cord",    # (P2)
		"sea_beds cfg", "sea_beds _nets", "window_lights cfg", "window_rooms mat", "window_rooms _kinds", "window_rooms _proto",    # (V11: the numbers, the one glass material, what kind of opening each kit piece is; V12b: the sea floor's numbers and the net of light)
		"Field: walls_store", "Field: _kit_copies", "Field: _stone_kms", "look level1", "kit _meshes", "gozzo_new parts", "gozzo_new _tips", "gozzo_new _him", "gozzo_new _paint", "rowing cfg", "big_boats cfg", "sail_gozzo cfg", "sail_gozzo _hull", "sail_gozzo _fittings", "sail_gozzo _rig", "big_boats _paint", "big_boats _rig", "big_boats _hull", "big_boats _logs", "prop_kit _rough", "kiln_smoke _mat", "kiln_smoke _ember_mat",
		"prop_kit lamp_glow", "game: mats", "net_show parts", "net_show him", "net_show _net_look", "net_show _net_dry", "net_show _drop_look", "net_show _fish_look", "net_show _child_look", "net_show _oar_look", "sea hull_keys", "sea hull_tex", "sea _hull_img", "sea hull_reach", "Field: zd_fill_mi", "Field: zd_line_mi", "Field: zd_fill_mat", "Field: zd_line_mat", "GameUI: zone_layer",
		"HandLoads: _here", "HandLoads: _simple", "HandLoads: _files", "HandLoads: _room",
		"HandLoads: _of", "HandLoads: _want", "CartLoads: _of", "CartLoads: _want", "CartLoads: _plans", "DeliverView: cfg", "DeliverView: _pics", "DeliverView: _faint", "GameUI: _zone_icons", "GameUI: _zone_for",
		"door_steps cfg", "press_yard cfg", "door_steps flight_cfg", "door_steps_view _side", "door_steps_view _bar", "door_steps_view _iron", "stone_wall _mortar", "stone_wall _capm",
		"wind cfg", "wind _way", "wind _for", "sailing_boat _files", "sailing_boat _held", "hoist cfg", "hoist_man data", "hoist_man stuff", "hoist_show _files", "Field: _late", "hoist_show _held", "hoist_show _parts"],              # (T2: the wind and the crew, read when the first big boat is there; T4, 25 Dec: the sailing gozzo's numbers and its three parts, read when the first one is drawn; D2: the garden walls' materials; the terraces used to ask for them at the start)
	"kept by what it looks like, so the old town's is never taken for the new one's": ["cargo _signs",    # (FPS2: the name of a deck's load, by what is on it)
		"cart_roads _maps", "cart_roads _jobs", "cart_shade _bare", "cart_shade _known", "cart_shade _jobs", "CartShade: _begun", "CartShade: _left", "CartShade: _doing", "Ahead: _t", "Ahead: _shade", "CartShade: _pieces", "CartShade: _drawn",    # (N20: brought up to date the next time it is asked)
		"drawn_ground _busy", "drawn_ground _isles",    # (D4: and _ground_wrong below looks whether that is so)
		"households _graphs", "households _graph_order",
		"households _asked", "plots _smoothed", "field_base _heights"],
	"counts up with every change, or measures time": ["Sea: _ride_turn", "live_fish moments",    # (FPS2: pictures; how often a moment of a live day was worked out)
		"who_carries went", "LiveLoads: _turn", "LiveLoads: _plans", "LiveLoads: _hour_for", "LiveLoads: _hour_real",    # (O11: pictures, plans, the hour of the last picture)
		"step_works version", "step_works _next",    # (ST1)
		"town_book cfg", "town_book version", "town_book_facts ms",    # (BOOK1)
		"town_window cfg", "town_window version", "town_window epoch",    # (WINDOW1)
		"levelling turn", "CartShade: last_ms",
		"Field: _cut_done",    # (N5c: hangs on walls_near, which counts up; until then Ramps.version was in it too, so it was never the same twice and passed for something that changes by itself)
		"sea wave_no", "SeaMirror: _wave_no",    # (ROUGH1: counts how often the waves were worked out)
		"map_layers version", "game: _faded", "Field: _layers_v", "Field: walls_near", "Field: _lane_ys_key", "Field: _f2_sig", "Field: _zd_fill_ver", "Field: _f2_ran",
		"Field: _f2_skipped", "Field: water_ms", "Field: water_marks_ms", "Field: replan_ms", "freeze_log _worst_ms", "freeze_log _parts", "freeze_log _lately_t", "freeze_log _minute_stops", "freeze_log _minute_t", "freeze_log _loading_ms", "freeze_log _last_full", "stone_wall last_count",
		"HillGrass: laid_ms", "freeze_log cost_us", "roof_tiles built", "roof_tiles build_ms", "Sea: _n_frame", "Sea: _n_polish",
		"net_show _fed", "net_show _ticked", "net_show _clock", "Field: works_ms", "Field: cottages_ms", "Movers: frame_us", "GroundCover: ms", "GroundCover: use_ms", "GroundCover: use_ways", "GroundCover: use_squares",    # (LOOK2: the last two)
		"night_sky _turned", "sea _clock", "sea _clock_frame", "sea _pace", "sea _step", "big_boats _clock", "sailing_boat clock", "Wakes: _clock", "Wakes: _turn", "Wakes: _part"],
	"says which tufts are to be laid again when the camera is near": ["HillGrass: _stale"],
	"what the command line says": ["field_base _flags"],
}

var src := {}
var full := false                         # was there enough of a town to prove anything?


func run(main) -> void:
	m = main
	f = m.field
	HarbourSite.ready()
	HarbourSite.cfg.masons.on = true                          # HARB1 (tests/play/flags.gd turns it off for check scripts)
	Growth.speed = "paused"                                   # (the speed is a setting: New game leaves it as it is)
	f.new_game()
	await _settle()
	var a := _all()
	f.new_game()
	await _settle()
	var b := _all()
	var noise := {}                                           # what differs between two new games in a row: clocks, counters, caches filling up
	for k in b:
		if not a.has(k) or a[k] != b[k]:
			noise[k] = true
	print("New game: %d things looked at, %d of them differ between two new games in a row" % [b.size(), noise.size()])
	if QA.has("noise"):
		for k in noise:
			print("  noise: %s: %s -> %s" % [k, str(a.get(k, "-")).left(110), str(b[k]).left(110)])
	await _use_everything()
	var c := _all()
	var changed := 0
	for k in b:
		changed += int(c.get(k) != b[k] and not noise.has(k))
	print("New game: the town changed %d of them" % changed)
	f.new_game()
	await _settle()
	var d := _all()
	var left := 0
	var kept := []
	for why in KEPT:
		kept.append_array(KEPT[why])
	for k in b:
		if not noise.has(k) and d.get(k) != b[k] and not kept.has(k):
			left += 1
			print("  left over: %s: %s -> %s%s" % [k, str(b[k]).left(150), str(d.get(k, "-")).left(150), _differs(str(b[k]), str(d.get(k, "-")))])
	var wrong := _ground_wrong()
	print("New game: the drawn ground beside the cliffs is remembered in %d squares of the town; %d things remembered are no longer true" % [DrawnGround._busy.size(), wrong])
	left += wrong
	if not full:
		print("New game: the town did not use every tool: FAIL")
	print("New game: %d left over: %s" % [left, "PASS" if left == 0 and full else "FAIL"])
	m.get_tree().quit(0 if left == 0 and full else 1)


## D4: what DrawnGround remembers of the town (where anything is built or trodden, how far each spot has given way), worked out again from
## the maps as they are now: how many answers are no longer true?
func _ground_wrong() -> int:
	var wrong := 0
	for b in DrawnGround._busy:
		wrong += int(DrawnGround._busy[b] != DrawnGround._any(b))
	for i in DrawnGround._isles:
		var g = DrawnGround._isles[i]
		for k in g.sunk.size():
			var was: float = g.sunk[k]
			if was >= 0.0:
				g.sunk[k] = -1.0
				wrong += int(absf(DrawnGround.drop(g, k) - was) > 0.001)
	return wrong


func _settle() -> void:
	f.finish_steps()
	var until := Time.get_ticks_msec() + 1500                 # (some things are drawn twice a second)
	while Time.get_ticks_msec() < until:
		await _frames(4)
	f.finish_steps()


# ---------------------------------------------------------------- everything the game remembers

func _all() -> Dictionary:
	var out := {}
	var files: Array = Array(DirAccess.get_files_at("res://scripts/")) + Array(DirAccess.get_files_at("res://scripts/field/")).map(func(x): return "field/" + x) + Array(DirAccess.get_files_at("res://scripts/ui/")).map(func(x): return "ui/" + x)   # (S2, ARCH2: the field's files too)
	for p: String in files:
		if not p.ends_with(".gd"):
			continue
		var path := "res://scripts/" + p
		if not src.has(path):
			var names := []
			var re := RegEx.create_from_string("(?m)^static var (\\w+)")
			for hit in re.search_all(FileAccess.get_file_as_string(path)):
				names.append(hit.get_string(1))
			src[path] = names
		var sc: GDScript = load(path)
		for n in src[path]:
			out["%s %s" % [p.get_file().get_basename(), n]] = _short(sc.get(n))
	var who := {"plots": f.plots, "families": f.households, "lane stone": f.lane_stone, "quays": f.quays(), "game": m}
	_with_script(m, who)                                      # the field, the screens, the trees, the carts and people, the ground cover ...
	for w in who:
		for q in (who[w] as Object).get_property_list():
			if int(q.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE:
				out["%s: %s" % [w, q.name]] = _short((who[w] as Object).get(q.name))
	var drawn := {}
	_drawn(m, "", drawn)
	for k in drawn:
		out["drawn " + k] = str(drawn[k])
	return out


## Every node of the game with a script of its own, by its name.
func _with_script(n: Node, out: Dictionary) -> void:
	for c in n.get_children():
		if c.is_queued_for_deletion():
			continue
		if c.get_script() != null and not str(c.name).begins_with("@"):
			out[str(c.name)] = c
		_with_script(c, out)


## A value as short text that is the same for the same contents: big ones as their size and a digest.
func _short(v) -> String:
	var t := _text(v, 0)
	if t.length() <= 200:
		return t
	var said := "%s ... (%d letters, %s)" % [t.left(90), t.length(), t.md5_text().left(8)]
	if t.length() < 3000:
		whole[said] = t
	return said


var whole := {}                           # the long ones, so that a left over can say which part of it differs


## The parts of two long texts that are not in the other: "_seen=12 -> _seen=15".
func _differs(was: String, now: String) -> String:
	if not whole.has(was) or not whole.has(now):
		return ""
	var a: PackedStringArray = str(whole[was]).split(", ")
	var b: PackedStringArray = str(whole[now]).split(", ")
	return " | differs: %s -> %s" % [", ".join(Array(a).filter(func(x): return not b.has(x))).left(400), ", ".join(Array(b).filter(func(x): return not a.has(x))).left(400)]


func _text(v, deep: int) -> String:
	if deep > 6:
		return "..."
	match typeof(v):
		TYPE_OBJECT:
			if v == null or not is_instance_valid(v):
				return "none"
			if v is Mesh:
				var n := 0
				for i in (v as Mesh).get_surface_count():
					n += (v as Mesh).surface_get_array_len(i) if v is ArrayMesh else 0
				return "mesh %d/%d" % [(v as Mesh).get_surface_count(), n]
			if v is CanvasItem:
				return "%s %s" % [v.get_class(), "seen" if (v as CanvasItem).visible else "hidden"]
			if v is RefCounted and v.get_script() != null and deep < 3:
				var parts := PackedStringArray()
				for q in v.get_property_list():
					if int(q.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE and not q.name in ["ms", "ms_parts"]:      # (those only say how long something took: the harbour's)
						parts.append(q.name + "=" + _text(v.get(q.name), deep + 1))
				return "{" + ", ".join(parts) + "}"
			return v.get_class()
		TYPE_DICTIONARY:
			var parts := PackedStringArray()
			for k in v:
				parts.append(_text(k, deep + 1) + ": " + _text(v[k], deep + 1))
			return "{" + ", ".join(parts) + "}"
		TYPE_ARRAY:
			var parts := PackedStringArray()
			for x in v:
				parts.append(_text(x, deep + 1))
			return "[" + ", ".join(parts) + "]"
		TYPE_CALLABLE:
			return "callable" if (v as Callable).is_valid() else "no callable"
		TYPE_FLOAT:
			return "%.3f" % v
		TYPE_PACKED_BYTE_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_INT32_ARRAY:
			if v.size() > 200:
				return "%d numbers, %d" % [v.size(), hash(v)]
	return str(v)


## Every drawn thing, added up by where it hangs: how many meshes, points, copies, and how many are shown.
func _drawn(n: Node, at: String, out: Dictionary) -> void:
	for c in n.get_children():
		if c.is_queued_for_deletion() or n is CartLoads and not (c as Node3D).visible:   # (loads are made when first wanted, and kept)
			continue
		var name := str(c.name)
		var p := at
		if at.count("/") < 2 and not name.begins_with("@"):
			p = at + "/" + name
		if c is GeometryInstance3D:
			var e: Array = out.get(p, [0, 0, 0, 0, 0.0])
			e[0] += 1
			var box := (c as GeometryInstance3D).get_aabb() if (c as GeometryInstance3D).is_visible_in_tree() else AABB()
			e[4] = snappedf(float(e[4]) + box.position.dot(Vector3(1, 3, 7)) + box.size.dot(Vector3(2, 5, 11)), 0.1)   # any change of size or place shows in this sum
			e[3] += int((c as GeometryInstance3D).is_visible_in_tree())
			if c is MeshInstance3D and (c as MeshInstance3D).mesh is ArrayMesh:
				for i in ((c as MeshInstance3D).mesh as ArrayMesh).get_surface_count():
					e[1] += ((c as MeshInstance3D).mesh as ArrayMesh).surface_get_array_len(i)
			if c is MultiMeshInstance3D and (c as MultiMeshInstance3D).multimesh != null:
				var mm := (c as MultiMeshInstance3D).multimesh
				if (c as GeometryInstance3D).is_visible_in_tree():
					# (the hill's grass: how many tufts of a square show goes with the camera's distance, and the camera glides: count what is laid)
					e[2] += mm.instance_count if mm.visible_instance_count < 0 or p.begins_with("/HillGrass") else mm.visible_instance_count
			out[p] = e
		elif c is Control and (c as Control).is_visible_in_tree() and (c is PanelContainer or c is Panel or c is Window):
			out["window " + p + "/" + name] = "open"
		_drawn(c, p, out)


# ---------------------------------------------------------------- a town that uses every tool

## Where the land meets the water east of the well, on the line z.
func _waterline(z: float) -> Vector2:
	var x := 80.0
	while x < 150.0 and PlotField.height(x, z) > 0.1:
		x += 0.25
	return Vector2(x, z)


var _since := 0
func _say(what: String) -> void:
	print("New game: %s: done, %.0f s" % [what, (Time.get_ticks_msec() - _since) / 1000.0])
	_since = Time.get_ticks_msec()


func _use_everything() -> void:
	_since = Time.get_ticks_msec()
	PlotDraw.mode = "off"                                     # (the scripted game approves suggested plots; shapes are drawn below)
	Suggest.mode = "every"
	f.refresh()
	Growth.speed = "slow"
	var fs := FreshStart.new()
	fs.quiet = true
	await fs.run(f, int(QA.arg("days", "106")))               # places, draws, approves, gives trades, spends points, sends boats, sets routes (C1: the old way, which needs no window)
	f.finish_steps()
	_say("the scripted game")
	Growth.speed = "paused"
	for tid in Towns.ids():
		var b := Towns.book(tid)
		b.purse = 9000
		for g in ["stone", "wood", "lime", "clay", "pottery", "cloth", "bread", "oil"]:
			b.stock[g] = 400
	var used := {}
	f.plots.add_path([Vector2(92, 12), Vector2(90, 26), Vector2(84, 40), Vector2(72, 46), Vector2(56, 44)], false)
	f.cart_mode = true
	f.plots.add_path([Vector2(66, -52), Vector2(60, -40), Vector2(58, -28)], false, true)
	f.cart_mode = false
	f.refresh()
	_say("two more lanes")
	used["terrace walls"] = 0                                 # K7
	for at in [Vector2(84, 20), Vector2(66, 0), Vector2(75, -9)]:
		used["terrace walls"] += int(not (load("res://tests/qa/player_terraces.gd").build(f, at, 24.0) as Dictionary).is_empty())
	m.terraces.all_now()
	_say("%d terrace walls" % used["terrace walls"])
	used["salt pans"] = 0                                     # O14: on another island, for the coin of this town
	Chart.see("Palmaria")
	f.set_tool("terrace")
	f.terraces().choose("salt")
	f._hover = (Island.isles[Island.index_of("palmaria")].at as Vector2) + Vector2(24, -46)
	f._hover_ok = true
	for i in 60:
		f._draw_preview()
	f.salts().click()
	used["salt pans"] = SaltPans.list.size()
	f.set_tool("select")
	_say("%d salt pans: %s" % [used["salt pans"], f.salts().said])
	# Change plots: ground cleared, two plots joined, one half picked
	f.set_tool("edit")
	var free: Array = f._empty.filter(func(h): return f.edit_can_pick(h))
	if free.size() > 4:
		PlotEdit.picked = [f.house_id(free[0])]
		used["ground cleared"] = f.edit_delete()
		free = f._empty.filter(func(h): return f.edit_can_pick(h))
		for i in free.size() - 1:
			PlotEdit.picked = [f.house_id(free[i]), f.house_id(free[i + 1])]
			if f.edit_merge_why() == "":
				used["plots joined"] = f.edit_merge()
				break
		PlotEdit.picked = [f.house_id(f._empty[-1])]
	PlotDraw.mode = ""
	Suggest.mode = ""
	f.refresh()
	_say("Change plots")
	# Plots: a shape planned, a shape approved, one half drawn
	used["shapes"] = (await _draw_quick([Vector2(88, 24), Vector2(83, 37), Vector2(75, 32), Vector2(80, 20)])).size()
	f.zd_approve(PlotDraw.all_houses())
	used["shapes 2"] = (await _draw_quick([Vector2(92, 30), Vector2(87, 43), Vector2(95, 47), Vector2(99, 33)])).size()
	used["cistern"] = f.place_service("cistern", Vector2(70, 34))
	f.refresh(false)
	# at the water
	_say("shapes and a cistern")
	used["quay"] = "no place"
	for z in range(-40, 30, 5):
		if str(used.quay) != "":
			var P: Dictionary = f.quays().look([_waterline(z), _waterline(z + 8), _waterline(z + 16)])
			used["quay"] = f.quays().build(P) if str(P.get("why", "")) == "" else str(P.why)
	_say("a quay")
	f.wall_pts = []
	for from in [Vector2(103, -30), Vector2(102, -24), Vector2(101, -18), Vector2(98, 20)]:
		for out in [Vector2(14, -4), Vector2(16, 4), Vector2(10, 10)]:
			if not used.get("breakwall", false) and f.wall_check([from, from + out]) == "":
				f.set_tool("place")
				f.place_kind = "breakwall"
				f.wall_pts = [from, from + out]
				used["breakwall"] = f.wall_finish()
	_say("a breakwall")
	for z in range(-40, 40, 4):
		var pl: Dictionary = f.pier_plan(Vector2(100, z), Vector2(114, z))
		if str(pl.why) == "":
			used["pier"] = f.place_pier(pl)
			break
	_say("a pier")
	used["decorations"] = (load("res://tests/qa/decor_dress.gd") as GDScript).new(f).dress(f.services[0].at, 30)      # DECO1
	_say("decorations")
	used["piazza raised"] = f.nudge_piazza(f.services[0], true)
	_say("the piazza raised")
	used["piazzetta"] = "no place"
	for x in range(50, 90, 5):
		for z in range(-40, 30, 5):
			if used.piazzetta != "":
				var q := PackedVector2Array([Vector2(x, z), Vector2(x + 7, z), Vector2(x + 7, z + 7), Vector2(x, z + 7)])
				if str(f.piazzetta_plan(q).why) == "":
					used["piazzetta"] = f.place_piazzetta(q)
	_say("a piazzetta")
	for s in f.services.filter(func(q): return Towns.has_piazza(str(q.kind))):
		used["piazza bigger"] = f.enlarge_piazza(s)
		if used["piazza bigger"] == "":
			break
	_say("the piazza bigger")
	# families, trades, a house being made bigger, days
	Growth.speed = "slow"
	await _days(3)
	Growth.speed = "paused"
	_say("three days")
	used["cottages"] = Play.fixed.keys().filter(func(id): return str(id).begins_with("cot:")).size()
	# things left open and half done, as when a player presses New game in the middle of something
	f.wall_pts = [Vector2(103, -30), Vector2(110, -34)]
	f.show_town(0)
	f.picked = f.plots.houses[0].m
	f._fill_picker()
	f.set_tool("draw")
	f.drawing = [Vector2(60, 0), Vector2(70, 0)]
	f._hover = Vector2(75, 5)
	f._draw_preview()
	await _frames(3)
	used["yards cut into the hill"] = f.yards.size()
	used["garden walls"] = f.lane_stone._kept.keys().filter(func(k): return k is String).size()
	used["kinds of building"] = Uses.cfg.size() if f.services.is_empty() else _kinds()
	used["towns"] = Towns.ids().size()
	print("New game: tools used by hand: " + str(used))
	full = used.towns > 1 and used["kinds of building"].size() > 25 and used["garden walls"] > 0 and int(used.shapes) > 0 \
		and str(used.quay) == "" and str(used.pier) == "" and str(used.piazzetta) == "" and bool(used.breakwall) and int(used.cottages) > 0
	used["stairs begun"] = 1 if QA.has("nostairs") else _stairs()                          # ST1: stairs half built
	full = full and used["stairs begun"] == 1
	print("New game: stairs half built: %d" % used["stairs begun"])
	f.plots.remove_path(f.plots.paths.size() - 1)             # and a click the town has only half followed (28 Dec 2026)
	PlotField.spread = true                                   # (as in play; off in a check: then nothing is left to follow)
	f.refresh_soon(true)
	await _frames(2)
	PlotField.spread = false
	print("New game: pressed while the town still follows a click: %s" % str(f.town_behind()))
	full = full and f.town_behind()


## ST1: stairs begun at the first edge of a road where there is room.
func _stairs() -> int:
	for t in Towns.books:
		Towns.book(int(t)).stock["stone"] = 60
	f.stairs().patience_ms = 1000.0
	for L in f.plots.lines.slice(0, f.plots.lines.size() - 1):
		for i in range(2, L.pts.size() - 2, 2):
			for sd in [-1.0, 1.0]:
				var q: Vector2 = L.pts[i] + L.nrm[i] * sd * (f.plots.half_w + 0.3)
				f._hover = q
				f._hover_ok = true
				f._ray = [Vector3(q.x, PlotField.height(q.x, q.y) + 50.0, q.y), Vector3.DOWN]
				var F: Dictionary = f.stairs().look()
				if F.has("n") and not F.has("why") and not F.has("own"):
					f.stairs().build(F)
					f._ray = []
					return preload("res://scripts/step_works.gd").list.size()
	return 0


func _kinds() -> Array:
	var out := []
	for s in f.services:
		if not out.has(str(s.kind)):
			out.append(str(s.kind))
	return out
