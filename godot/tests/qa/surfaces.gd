extends RefCounted
## SURF1 (29 Dec 2026): what the surfaces cost the graphics card at each zoom. A measuring tool only: nothing here is part of the game, nothing is kept, and with nothing switched on not one dot of
## the picture is other than in the game. Made for v1.533 and Godot 4.8 (it changes the shaders' own words, so another version may have to be looked at again: it says so when it finds something else).
##   godot --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/surfaces.gd --part=plain|far|people|passes [--views=usual,close,high,out] [--shot=x.jpg] [--short] [--pictures] [--only=word;word]
## How: every material belongs to a group (walls, roofs, ground, rocks, sea, plants, rest). "plain" gives it a copy of its own shader that keeps the shape, the movement, the holes of the leaves and the shadows,
## and works out one grey. "far" gives walls, roofs, paving and ground a copy that asks first: further off than so many metres? Then only the picture and the colour, without bumps, depth and fine work.
## Each step: as it is, then changed, then back, in a pause and with the clock standing still; after each step the picture is laid on the first one, dot by dot, to see that everything is back.
const QA := preload("res://tests/qa/qa.gd")

const WALLS := ["plaster", "plaster_tex", "weathered_plaster", "dressed_stone", "painted_wood", "window_rooms", "stone_wall", "wall_mortar", "rough_stone"]
const ROOFS := ["roof_tiles", "roof"]
const GROUND := ["field", "paving", "ground", "yard_earth", "soft_foot", "wall_foot", "quay_fill", "terrace_steps", "terrace_face", "terrace_wall", "boat_ramp"]
const ROCKS := ["cliff_solid", "cliff_skin", "cliff_stone", "rock", "wet_rock"]
const PLANTS := ["hill_plant", "cliff_bush", "ground_plant", "vine_leaves", "hill_grass", "plants", "leaf_cards", "pine_needles", "lemon_leaves"]
const PEOPLE := ["people", "bones_man", "bones_haul", "bones_rower", "haul_man", "toss_man", "crew", "crew_man", "net_child", "hand_far"]
const REST := ["mule", "cart", "gozzo", "big_hull", "oar_go", "net_fish", "salt_stone", "salt_heap"]      # (ropes, nets, wakes and signs are left as they are: they are see-through, and hardly anything)
const GREY := "vec3(0.42)"

var tree: SceneTree
var main
var rid: RID
var part := "plain"                    # which of the three tests (only its copies are made: each takes a second or two)
var short := false                      # --short: hardly any time per step, for a machine without a graphics card: that it runs, and the pictures
var group := {}                         # material -> its group
var plain := {}                         # material -> [on, off]
var far := {}                           # the same, "simple far off"
var now := {}                           # material -> "plain" or "far", what is on
var made := {}                          # shader -> {"plain": Shader, "far": Shader}
var needed := []                        # the groups that the steps of this run change: only these get copies
var figures := []                       # what draws people
var beasts := []                        # and mules and carts
var hidden := []
var no_corners := false
var had := {}
var first: Image                        # the picture as it is, for this view
var wrong := 0


func run(m) -> void:
	main = m
	tree = m.get_tree()
	short = QA.has("short")
	part = QA.arg("part", {-7: "plain", -8: "far", -9: "people", -10: "passes"}.get(int(QA.arg("days", "-7")), "plain"))
	var vp: Viewport = m.get_viewport()
	rid = vp.get_viewport_rid()
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	PlotField.spread = true
	MoversView.on = true
	vp.disable_3d = short
	for i in 60: await tree.process_frame
	while not m.field._steps.is_empty(): await tree.process_frame
	vp.disable_3d = false
	var Q: Object = load("res://scripts/quality.gd")
	Q.call("ready")
	Q.call("set_level", "high", false)                      # (false: never kept)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for g in [&"surf_d", &"surf_w"]: RenderingServer.global_shader_parameter_add(g, RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 1.0e6)      # (from how many metres simple: roofs and ground; walls and paving)
	RenderingServer.frame_pre_draw.connect(_say_again)
	if m.field.game_ui: m.field.game_ui.hidden = true         # (else the game shows them again by itself)
	for u in m.get_children() + m.field.get_children():       # (the panels and writing: the clock on them would spoil the comparing)
		if (u is CanvasLayer or u is CanvasItem) and u.visible: u.visible = false
	print("PC test: surf: part '%s', %s, %s, Godot %s, window %s, High drawn at %.2f, smoothing %d" % [part, RenderingServer.get_video_adapter_name(), OS.get_processor_name(), Engine.get_version_info().string, str(DisplayServer.window_get_size()), vp.scaling_3d_scale, [0, 2, 4, 8][vp.msaa_3d]])
	var c = m.cam
	var big: int = Towns.ids()[0]
	for t in Towns.ids():
		if Play.families(int(t)) > Play.families(big): big = int(t)
	var well: Vector2 = Towns.book(big).at
	var spot := Vector3(well.x, maxf(0.0, c.ground_h(well.x, well.y)), well.y)
	print("PC test: surf: %d houses, %d families; he can zoom out to %.0f m" % [m.field.plots.houses.size(), Towns.ids().reduce(func(a, t): return a + Play.families(int(t)), 0), c.dist_max])
	var views := {"usual": 60.0, "close": 22.0, "high": 120.0, "out": float(c.dist_max)}
	for vn in QA.arg("views", {"people": "usual", "passes": "usual,high"}.get(part, "usual,close,high,out")).split(","):
		var yaw := 75.0 if vn != "close" else _clear_side(spot, views[vn])
		c.set_view({"target": spot, "yaw": yaw, "pitch": -36.0, "dist": views[vn], "fov": 45.0})
		Coin.clock = float(Coin.cfg.rent.every_seconds) * 0.42     # about ten in the morning
		if part == "passes": await _passes(vn)
		else: await _view(vn)
	Growth.speed = "paused"
	print("PC test: surf: %s" % ("after every step everything was back exactly" if wrong == 0 else "NOT EVERYTHING WAS BACK after %d steps: see the lines with NOT BACK" % wrong))
	print("PC test: surf: done")
	Engine.time_scale = 1.0                                  # (it stood at 0 for the measuring: a timer would never ring)
	tree.quit()                                              # (the usual way, not killed: so that the last lines reach the file run.ps1 reads)


## Close by a roof between the eye and the well would fill half the picture: of eight sides, the one with the most room between that line and the nearest house.
func _clear_side(spot: Vector3, dist: float) -> float:
	var at := []
	var todo := [main]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		if n is Node3D and (n.has_node("Wall0") or n.has_node("Roof")): at.append(Vector2(n.global_position.x, n.global_position.z))
		else: todo.append_array(n.get_children())
	var best := 75.0
	var most := -1.0
	for k in 8:
		main.cam.set_view({"target": spot, "yaw": 75.0 + 45.0 * k, "pitch": -36.0, "dist": dist, "fov": 45.0})
		var eye := Vector2(main.cam.global_position.x, main.cam.global_position.z)
		var room := 1.0e6
		for h in at: room = minf(room, h.distance_to(Geometry2D.get_closest_point_to_segment(h, eye, Vector2(spot.x, spot.z))))
		if room > most + 0.01: most = room; best = 75.0 + 45.0 * k
	print("PC test: surf: close by he looks from %.0f degrees: the nearest of %d houses is %.0f m from the line" % [best, at.size(), most])
	return best


# ---------------------------------------------------------------- one view

## The steps of a part: [name, what is on: {group: "plain" or "far"}, from how many metres off ([roofs and ground, walls and paving]), what is not drawn]
func _steps(vn: String) -> Array:
	var same := ["(nothing changed)", {}, 0.0, []]
	var out := []
	if part == "plain":
		var all := {}
		for g in ["walls", "roofs", "ground", "rocks", "sea", "plants", "rest"]: all[g] = "plain"
		out = [same, ["everything in one plain grey", all, 0.0, []]]
		for g in [["walls, windows and shutters", "walls"], ["roofs", "roofs"], ["ground, paving and terraces", "ground"], ["sea", "sea"], ["leaves and plants", "plants"], ["rocks and cliffs", "rocks"], ["everything else (goods, boats, people)", "rest"]]:
			out.append(["plain: " + g[0], {g[1]: "plain"}, 0.0, []])
	elif part == "far":
		var land := {"walls": "far", "roofs": "far", "paving": "far", "field": "far"}
		out = [same]
		# (looked at side by side, 29 Dec 2026: plastered walls lose their streaks and cracks nearer than 60 m, and paving its joints; roofs and open ground look alike from 30 m)
		var both := [30.0, 60.0]
		var ds: Array = {"close": [both, [60.0, 60.0]], "usual": [both, [60.0, 60.0]], "high": [both, [120.0, 120.0]], "out": [both, [120.0, 120.0]]}[vn]
		for d in ds:
			out.append(["roofs, ground from %d m, walls, paving from %d m" % [int(d[0]), int(d[1])], land, d, []])
		if vn in ["usual", "high"]:
			for g in [["roofs", "roofs", 30], ["open ground", "field", 30], ["walls", "walls", 60], ["paving", "paving", 60]]:
				out.append(["only %s simple from %d m" % [g[0], g[2]], {g[1]: "far"}, both, []])
		if vn in ["close", "usual"]: out.append(["simple nowhere, only asked for", land, [1.0e6, 1.0e6], []])
	elif part == "passes":
		var all := {}
		for g in ["walls", "roofs", "ground", "rocks", "sea", "plants", "rest"]: all[g] = "plain"
		out = [["as it is", {}, 0.0, []], ["no shadows from the sun", {}, 0.0, [], "shadows"], ["no dark corners", {}, 0.0, [], "corners"], ["everything in one plain grey", all, 0.0, []], ["as it is, again", {}, 0.0, []]]
	else:
		out = [same, ["nobody drawn", {}, 0.0, ["people"]], ["nobody drawn, no mules, no carts", {}, 0.0, ["people", "beasts"]]]
	var only := QA.arg("only")
	if only != "": out = out.filter(func(s): return Array(only.split(";")).any(func(w): return String(s[0]).contains(w)))
	return out


func _view(vn: String) -> void:
	Engine.time_scale = 1.0
	Growth.speed = "slow"
	var people := part == "people"
	for s in _steps(vn):
		for g in s[1]: needed.append_array(["ground", "paving", "field"] if g == "ground" else [g])
	await _measure(0.0 if short else (45.0 if people else 5.0), 40 if not short else (60 if people else 3))            # (people come out, boats go, near roofs and grass are laid)
	if people:
		await _collect()
		_count_people()
		if not short: await _people_1x()
	Growth.speed = "paused"
	for i in (4 if short else 40): await tree.process_frame     # (the sea comes to rest)
	Engine.time_scale = 0.0                                  # (and the leaves)
	await _at_rest()
	if not people: await _collect()
	var steps := _steps(vn)
	# every changed shader once beforehand: the card's own programs for them are made ready now and not while it is timed
	for s in steps:
		_step(s)
		await _ready_to_time()
	_step([])
	await _ready_to_time()
	if not short: await tree.create_timer(2.0, true, false, true).timeout
	first = await _at_rest()
	var start := await _measure(1.0)
	print("PC test: surf: %s view, High as it is: a picture %.1f ms, the card %.1f ms, the processor's drawing %.1f ms; %d things, %d calls, %dk triangles" % ([vn] + start.slice(0, 6)))
	var secs := float(QA.arg("secs", "0" if short else "1.2"))
	var got := {}
	var shot := QA.arg("shot")
	if shot != "": first.save_jpg(shot.replace(".jpg", "-%s-high.jpg" % vn), 0.88)
	for r in (1 if short else 2):
		var order: Array = steps + [steps[0]] if steps[0][1].is_empty() and steps[0][3].is_empty() else steps.duplicate()
		if r == 1: order.reverse()
		var a := await _measure(secs)
		for s in order:
			if not short and Time.get_ticks_msec() > 38 * 60000:      # (run.ps1 stops a run after 45 minutes: rather end by itself)
				print("PC test: surf: %s, round %d | %s | not done: no time left" % [vn, r + 1, s[0]]); continue
			_step(s)
			var b := await _measure(secs)
			var how := {"mean": 0.0, "max": 0.0}
			if r == 0:
				var p := await _photo()
				how = first.compute_image_metrics(p, false)
				if shot != "" and (QA.has("pictures") or String(s[0]).begins_with("everything") or String(s[0]).begins_with("roofs, ground")):
					p.save_jpg(shot.replace(".jpg", "-%s-%s.jpg" % [vn, String(s[0]).replace(" ", "_").replace(",", "").replace(":", "").replace("(", "").replace(")", "")]), 0.88)
			_step([])
			var a2 := await _measure(secs)
			var back: Dictionary = first.compute_image_metrics(await _photo(), false)
			var good: bool = back.max == 0.0 or back.mean < 0.002 and back.max < 12.0
			if not good: wrong += 1
			var d := []
			for i in 6: d.append(b[i] - (a[i] + a2[i]) * 0.5)      # (against as it is just before and just after)
			(got.get_or_add(s[0], []) as Array).append(d)
			print("PC test: surf: %s, round %d | %-52s | card %6.1f -> %6.1f -> %6.1f ms (%+.1f) | picture %6.1f -> %6.1f -> %6.1f | processor's drawing %+.1f | looks other by %.2f of 255, %d at most | %s" % [
				vn, r + 1, s[0], a[1], b[1], a2[1], d[1], a[0], b[0], a2[0], d[2], how.mean, how.max, "back exactly" if back.max == 0.0 else ("back (%.4f, %d at most)" % [back.mean, back.max] if good else "NOT BACK: %.3f, %d at most" % [back.mean, back.max])])
			a = a2
	_table(vn, got, start)


## The table of a view, the best first. Noise = the most by which two equal measurings differed: what is under it is no gain.
func _table(vn: String, got: Dictionary, start: Array) -> void:
	var noise := [0.0, 0.0, 0.0]
	for d in got.get("(nothing changed)", []):
		for i in 3: noise[i] = maxf(noise[i], absf(d[i]))
	print("PC test: surf: TABLE %s | High as it is: card %.1f ms, picture %.1f ms, processor's drawing %.1f ms | two equal runs differ by up to: card %.1f, picture %.1f, processor %.1f ms" % [vn, start[1], start[0], start[2], noise[1], noise[0], noise[2]])
	var rows := []
	for k in got:
		if k == "(nothing changed)": continue
		var s := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
		for d in got[k]:
			for i in 6: s[i] += d[i] / got[k].size()
		var apart := 0.0
		for d in got[k]: apart = maxf(apart, absf(d[1] - s[1]))
		rows.append([s[1], k, s, apart])
	rows.sort_custom(func(x, y): return x[0] < y[0])
	for w in rows:
		print("PC test: surf: TABLE %s | %-52s | card %+6.1f ms (the rounds differ by %.1f)%s | picture %+6.1f ms | processor's drawing %+5.1f ms%s | things %+d, calls %+d" % [vn, w[1], w[2][1], w[3] * 2.0, "" if absf(w[2][1]) > noise[1] else " NO GAIN SEEN",
			w[2][0], w[2][2], "" if absf(w[2][2]) > noise[2] else " (none seen)", w[2][3], w[2][4]])


# ---------------------------------------------------------------- people

func _count_people() -> void:
	var n := 0
	for g in figures:
		if g.is_visible_in_tree() and not String(g.name).contains("_shade"):
			n += (g.multimesh.visible_instance_count if g.multimesh.visible_instance_count >= 0 else g.multimesh.instance_count) if g is MultiMeshInstance3D and g.multimesh else 1
	print("PC test: surf: %d people are drawn (%d things that draw them, %d for mules and carts)" % [n, figures.size(), beasts.size()])


## The clock runs, all shapes in full: with people, without, twice in turns. (What it costs to know where they walk stays in both.)
func _people_1x() -> void:
	for r in 2:
		for s in [["as it is", []], ["nobody drawn", ["people"]], ["nobody drawn, no mules, no carts", ["people", "beasts"]]]:
			_step([s[0], {}, 0.0, s[1]])
			await _measure(0.0, 30)
			var b := await _measure(12.0)
			print("PC test: surf: at 1x, turn %d | %-40s | a picture %.1f ms, the card %.1f ms, the processor's drawing %.1f ms; %d things, %d calls, %dk triangles" % ([r + 1, s[0]] + b.slice(0, 6)))
	_step([])


# ---------------------------------------------------------------- pass by pass (days -10): the same in two versions of Godot

class Stamp extends CompositorEffect:                        # writes down the card's own clock at one point of the picture
	var word := ""
	func _init(at := 0, w := "") -> void:
		effect_callback_type = at
		word = w
	func _render_callback(_t: int, _d: RenderData) -> void: RenderingServer.get_rendering_device().capture_timestamp(word)


## Where the card's time goes inside a picture: 1 the first painting (how far off, which way it faces), 2 shadows, dark corners and the colours, 3 the sky, 4 the see-through things, 5 the rest (smoothing, glow, tones).
func _passes(vn: String) -> void:
	for u in main.get_children() + main.field.get_children():
		if (u is CanvasLayer or u is CanvasItem) and u.visible: u.visible = false
	for s in _steps(vn): needed.append_array(s[1].keys() + (["paving", "field"] if s[1].has("ground") else []))
	Engine.time_scale = 1.0
	Growth.speed = "slow"
	await _measure(0.0 if short else 5.0, 3 if short else 40)
	Growth.speed = "paused"
	for i in (4 if short else 40): await tree.process_frame
	Engine.time_scale = 0.0
	await _at_rest()
	await _collect()
	var we: WorldEnvironment = main.find_children("*", "WorldEnvironment", true, false)[0]
	if we.compositor == null: we.compositor = Compositor.new()
	var were: Array = we.compositor.compositor_effects
	const POINTS := [[0, "s1"], [1, "s2"], [2, "s3"], [4, "s4"]]      # (before the solid things, after them, after the sky, after the see-through things)
	we.compositor.compositor_effects = were + POINTS.map(func(p): return Stamp.new(p[0], p[1]))
	var rd := RenderingServer.get_rendering_device()
	var vp: Viewport = main.get_viewport()
	var sun: Array = main.find_children("*", "DirectionalLight3D", true, false).filter(func(l): return l.visible and l.shadow_enabled)
	for s in _steps(vn):
		var off: String = s[4] if s.size() > 4 else ""
		_step(s)
		for l in sun: l.shadow_enabled = off != "shadows"
		no_corners = off == "corners"
		await _ready_to_time()
		await _measure(0.0)
		var got := [[], [], [], [], [], []]
		var t0 := Time.get_ticks_msec()
		while got[0].size() < 3 or not short and Time.get_ticks_msec() - t0 < 10000:
			await RenderingServer.frame_post_draw
			var at := {}
			for i in rd.get_captured_timestamps_count():
				var w := rd.get_captured_timestamp_name(i)
				at["a" if w.begins_with("vp_begin") else "z" if w.begins_with("vp_end") else w] = rd.get_captured_timestamp_gpu_time(i) / 1.0e6
			if at.size() < 6: continue
			var row := [at.z - at.a, at.s1 - at.a, at.s2 - at.s1, at.s3 - at.s2, at.s4 - at.s3, at.z - at.s4]
			for i in 6: got[i].append(row[i])
		for g in got: g.sort()
		print("PC test: surf: PASSES %s | %-32s | the card %6.1f ms = first painting %5.1f + shadows, corners, colours %5.1f + sky %4.1f + see-through %4.1f + the rest %4.1f | %d things, %d calls, %dk triangles | %d pictures" % ([vn, s[0]] + got.map(func(g): return g[g.size() / 2]) + [
			int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)) / 1000, got[0].size()]))
	no_corners = false
	_step([])
	we.compositor.compositor_effects = were


# ---------------------------------------------------------------- measuring

## The usual (middle) picture: [ms, card, the processor's drawing, things, calls, thousand triangles]
func _measure(secs: float, least := 0) -> Array:
	if least == 0: least = 1 if short else 10
	for i in (3 if short else 5): await tree.process_frame       # (the card's own time is told a picture or two later)
	var t0 := Time.get_ticks_usec()
	while not short and Time.get_ticks_usec() - t0 < 250000: await tree.process_frame
	var all := []; var gpu := []; var cpu := []
	t0 = Time.get_ticks_usec()
	var t := t0
	while all.size() < least or Time.get_ticks_usec() - t0 < secs * 1.0e6:
		await tree.process_frame
		var t2 := Time.get_ticks_usec()
		all.append((t2 - t) / 1000.0); t = t2
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu())
	all.sort(); gpu.sort(); cpu.sort()
	return [all[all.size() / 2], gpu[gpu.size() / 2], cpu[cpu.size() / 2], int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)) / 1000]


## What the game still lays a little of at every picture (grass, people at the stalls, near roofs) goes on in a pause too: wait until two pictures some way apart are alike.
func _at_rest() -> Image:
	RoofTiles.pump(-1.0)
	var was: Image
	var vp: Viewport = main.get_viewport()
	for i in 10:
		vp.disable_3d = short                                # (without a card: these pictures are not drawn)
		for k in 60 if short else 30: await tree.process_frame
		vp.disable_3d = false
		for k in 3: await tree.process_frame
		var is_ := await _photo()
		if was != null:
			var how: Dictionary = was.compute_image_metrics(is_, false)
			if how.max == 0.0: return is_
			if i == 9: print("PC test: surf: something still moves in the pause: %.4f of 255, %d at most" % [how.mean, how.max])
		was = is_
	return was


func _photo() -> Image:
	await RenderingServer.frame_post_draw
	var im: Image = main.get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	return im


## Until no more of the card's programs are asked for (at most 20 seconds).
func _ready_to_time() -> void:
	var was := -1
	var calm := 0
	var t0 := Time.get_ticks_msec()
	while calm < (1 if short else 12) and Time.get_ticks_msec() - t0 < 20000:
		await tree.process_frame
		var n := 0
		for k in [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]:
			n += int(Performance.get_monitor(k))
		calm = calm + 1 if n == was else 0
		was = n


# ---------------------------------------------------------------- the switches

func _step(s: Array) -> void:
	var want: Dictionary = s[1] if s.size() > 1 else {}
	if s.size() > 2 and s[2] is Array:
		RenderingServer.global_shader_parameter_set(&"surf_d", s[2][0])
		RenderingServer.global_shader_parameter_set(&"surf_w", s[2][1])
	for mat in group:
		var g: String = group[mat]
		var to: String = want.get(g, "")
		if g in ["paving", "field"] and to == "" and want.get("ground", "") == "plain": to = "plain"
		var is_: String = now.get(mat, "")
		if to == is_: continue
		if is_ != "": (plain if is_ == "plain" else far)[mat][1].call()
		now.erase(mat)
		if to != "" and (plain if to == "plain" else far).has(mat):
			(plain if to == "plain" else far)[mat][0].call()
			now[mat] = to
	for g in had:
		if is_instance_valid(g): g.visible = true
	had.clear()
	hidden = []
	for k in (s[3] if s.size() > 3 else []): hidden += figures if k == "people" else beasts
	_say_again()


## The game hides and shows figures by itself: said again before every picture.
func _say_again() -> void:
	if no_corners: main.env.ssao_enabled = false          # (the game sets it anew at every picture)
	for g in hidden:
		if is_instance_valid(g) and g.visible:
			had[g] = true
			g.visible = false


static func _word(m: Material) -> String:
	return m.shader.resource_path.get_file().get_basename() if m is ShaderMaterial and m.shader != null else ""


## Every material that is drawn, its group and its copies. Nothing is changed here.
func _collect() -> void:
	_step([])
	figures.clear(); beasts.clear()
	var todo := [main]
	var new := []
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		todo.append_array(n.get_children(true))
		if not n is GeometryInstance3D: continue
		var ms := []
		var mesh: Mesh = n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh else null)
		if n.material_override: ms.append(n.material_override)
		elif mesh:
			for i in mesh.get_surface_count(): ms.append(n.get_active_material(i) if n is MeshInstance3D else mesh.surface_get_material(i))
		if n.material_overlay: ms.append(n.material_overlay)
		var i := 0
		while i < ms.size():
			if ms[i] != null and ms[i].next_pass: ms.append(ms[i].next_pass)
			i += 1
		if ms.any(func(x): return _word(x) in PEOPLE) or String(n.name).begins_with("HandLoads"): figures.append(n)
		elif ms.any(func(x): return _word(x) in ["mule", "cart"]): beasts.append(n)
		var top: Node = n
		while top.get_parent() and top.get_parent() != main and top.get_parent() != main.field: top = top.get_parent()
		for m in ms:
			if m == null or group.has(m): continue
			var w := _word(m)
			var g := ""
			if m is ShaderMaterial:
				g = "walls" if w in WALLS else "roofs" if w in ROOFS else w if w in ["paving", "field"] else "ground" if w in GROUND else "rocks" if w in ROCKS else "plants" if w in PLANTS else "sea" if w == "water" else "rest" if w in PEOPLE + REST else ""
			elif m is BaseMaterial3D and m.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED and m.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA:
				var tn := String(top.name)
				g = "plants" if tn == "IslandTrees" else "rocks" if tn == "SeaRocks" or tn.begins_with("Boulders") or tn.begins_with("Crags") else "rest"
			if g == "": continue
			group[m] = g
			new.append(m)
	var t0 := Time.get_ticks_msec()
	if part != "people":
		for m in new:
			if group[m] in needed: _copies(m)
	var count := {}
	for m in group: count[group[m]] = count.get(group[m], 0) + 1
	if not new.is_empty(): print("PC test: surf: kinds of material: %s; their copies took %.0f s" % [str(count), (Time.get_ticks_msec() - t0) / 1000.0])


func _copies(m: Material) -> void:
	if m is ShaderMaterial:
		var own: Shader = m.shader
		if not made.has(own):
			var w := _word(m)
			var code := _whole(own.code, {})
			made[own] = {"plain": _shader(_plain_code(code, w)) if part in ["plain", "passes"] else null, "far": _shader(_far_code(code, w)) if part == "far" else null}
		if made[own].plain: plain[m] = [func(): m.shader = made[own].plain, func(): m.shader = own]
		if made[own].far: far[m] = [func(): m.shader = made[own].far, func(): m.shader = own]
		return
	var leaf: bool = m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED       # (its picture says where the holes are, so it stays)
	var to := {"normal_enabled": false, "roughness_texture": null, "roughness": 1.0, "metallic_texture": null, "metallic": 0.0, "ao_enabled": false, "heightmap_enabled": false, "detail_enabled": false, "rim_enabled": false, "clearcoat_enabled": false, "backlight_enabled": false}
	if not leaf: to.merge({"albedo_texture": null, "albedo_color": Color(0.68, 0.68, 0.68), "vertex_color_use_as_albedo": false, "uv1_triplanar": false})
	var own := {}
	for k in to: own[k] = m.get(k)
	plain[m] = [func(): for k in to: m.set(k, to[k]), func(): for k in own: m.set(k, own[k])]


static func _shader(code: String) -> Shader:
	if code == "": return null
	var s := Shader.new()
	s.code = code
	return s


# ---------------------------------------------------------------- the copies' words

## A shader's words with what it includes put in, without the notes and without the parts its #ifdef leave out (their brackets would be counted). seen: the files put in so far, and "#NAME" for each #define.
static func _whole(code: String, seen: Dictionary) -> String:
	var out := PackedStringArray()
	var ifs := []                                            # for each open #if: [is this part in use?, has one part been used?]
	for l in code.split("\n"):
		var at := l.find("//")
		if at >= 0 and not l.strip_edges().begins_with("#include"): l = l.left(at)
		var s := l.strip_edges()
		var on: bool = ifs.all(func(x): return x[0])
		if s.begins_with("#ifdef") or s.begins_with("#ifndef"):
			var yes: bool = seen.has("#" + s.get_slice(" ", 1).strip_edges()) == s.begins_with("#ifdef")
			ifs.append([yes, yes])
		elif s.begins_with("#elif"):
			var yes: bool = not ifs[-1][1] and seen.has("#" + s.get_slice("(", 1).get_slice(")", 0)) != s.contains("!")
			ifs[-1] = [yes, ifs[-1][1] or yes]
		elif s.begins_with("#else"): ifs[-1] = [not ifs[-1][1], true]
		elif s.begins_with("#endif"): ifs.pop_back()
		elif not on: continue
		elif s.begins_with("#include"):
			var p := s.get_slice("\"", 1)
			if not seen.has(p):
				seen[p] = true
				out.append(_whole((load(p) as ShaderInclude).code, seen))
		else:
			if s.begins_with("#define"): seen["#" + s.get_slice(" ", 1).get_slice("(", 0)] = true
			out.append(l)
	return "\n".join(out)


## Where a function's inside begins and ends: [first letter after {, place of the last }], or empty.
static func _inside(code: String, head: String) -> Array:
	var at := code.find(head)
	if at < 0: return []
	var a := code.find("{", at) + 1
	var deep := 1
	var i := a
	while i < code.length() and deep > 0:
		var ch := code[i]
		deep += 1 if ch == "{" else -1 if ch == "}" else 0
		i += 1
	return [a, i - 1, at]


static func _put_inside(code: String, body: String) -> String:
	var w := _inside(code, "void fragment()")
	return code.left(w[0]) + "\n" + body + "\n" + code.substr(w[1])


static func _without_light(code: String) -> String:
	var w := _inside(code, "void light()")
	return code if w.is_empty() else code.left(w[2]) + code.substr(w[1] + 1)


static func _plain_code(code: String, w: String) -> String:
	if _inside(code, "void fragment()").is_empty(): return ""
	var flat := "\tALBEDO = %s;\n\tROUGHNESS = 1.0;\n\tSPECULAR = 0.0;" % GREY
	match w:
		"soft_foot", "wall_foot":                             # (thin dark layers on the ground and walls: their work goes, the layer stays)
			code = _without_light(code)
			return _put_inside(code, "\tALBEDO = vec3(0.0);\n\tEMISSION = vec3(1.0);\n\tROUGHNESS = 1.0;" if w == "soft_foot" else "\tALBEDO = %s;\n\tALPHA = 0.0;" % GREY)
		"field":
			return _put_inside(code, "\tvec3 spot = isle_spot(wp.xz);\n\tif (on_bank.y < 0.5 && spot.z > 0.5 && texture(cut_tex, (spot.xy - cut_rect.xy) * cut_rect.zw).r > 0.5) {\n\t\tdiscard;\n\t}\n" + flat)
		"plaster":
			return _put_inside(code, "\tNORMAL_MAP = vec3(0.5, 0.5, 1.0);\n" + flat)
		"cliff_bush", "hill_plant", "vine_leaves", "plants", "leaf_cards", "pine_needles", "lemon_leaves":     # (the holes stay, so what is asked for them stays too)
			var b := _inside(code, "void fragment()")
			var body := code.substr(b[0], b[1] - b[0])
			var keep := PackedStringArray()
			for l in body.split("\n"):
				if not l.strip_edges().begins_with("BACKLIGHT ="): keep.append(l)
			return _put_inside(code, "\n".join(keep) + "\n\tALBEDO = vec3(0.12);\n")
		"ground_plant", "hill_grass":
			return _put_inside(code, "\tif (!FRONT_FACING) {\n\t\tNORMAL = -NORMAL;\n\t}\n\tALBEDO = vec3(0.12);\n\tROUGHNESS = 1.0;\n\tSPECULAR = 0.0;")
	return _put_inside(_without_light(code), flat)


## The first asks how far off the dot is; further than surf_d the short way, else its own words, untouched.
static func _far_code(code: String, w: String) -> String:
	if w == "field": return _far_field(code)
	var short_way: String = FAR.get(w, "")
	if short_way == "": return ""
	var b := _inside(code, "void fragment()")
	var dist := "surf_w" if w in WALLS or w == "paving" else "surf_d"
	var when := "length(VERTEX) > %s" % dist
	if w == "paving": when += " && sandy < 0.5 && seam < 0.5 && edge_uv.y <= 0.001"      # (a ragged edge has holes: worked out as ever)
	return _put_inside(code, ("\tNORMAL_MAP = vec3(0.5, 0.5, 1.0);\n" if w in ["plaster", "paving", "ground"] else "") + "\tif (%s) {\n\t%s {\n%s\n\t}\n\t} else {\n%s\n\t}" % [when, "if (!FIRST_PASS)" if code.contains("define FIRST_PASS") else "", short_way, code.substr(b[0], b[1] - b[0])]).replace("void vertex()", "global uniform float %s;\nvoid vertex()" % dist)


const FAR := {
	"plaster": "
	vec3 an = abs(wnrm);
	vec3 col;
	if (built > 0.5) {
		float h = wpos.y - v_house.y;
		vec2 way = normalize(vec2(-wnrm.z, wnrm.x) + vec2(1e-5, 0.0));
		if (way.x + way.y * 0.3 < 0.0) way = -way;
		vec2 suv = an.y > 0.7 ? wpos.xz : vec2(dot(wpos.xz, way), wpos.y);
		vec3 n1 = texture(noise_tex, suv * 0.045).rgb;
		vec4 st = texture(brick_tex, suv * built_m * mix(0.94, 1.08, v_house.x) + vec2(v_house.x * 7.3, v_house.x * 3.1));
		float is_stone = smoothstep(0.08, 0.2, st.a);
		col = st.rgb * (1.0 + is_stone * sin(6.2832 * (st.a * 5.3 + v_house.x * 9.7 + n1.r * 1.3)) * built_a.x) * mix(0.9, 1.08, n1.r);
		col *= bare_tint * v_house.z;
		col = mix(col, vec3(dot(col, vec3(0.333))) * vec3(0.98, 0.97, 0.90), built_grey);
		col *= mix(vec3(1.0), vec3(0.72, 0.70, 0.64), smoothstep(1.3, 0.0, h) * smoothstep(-2.6, -0.6, h) * built_b.z * (0.7 + wear * 0.6));
	} else {
		vec2 uv = an.y > 0.7 ? wpos.xz : vec2(wpos.x * an.z + wpos.z * an.x, wpos.y);
		float h = wpos.y - base_y;
		vec3 base = ground_h > 0.0 && h < ground_h ? ground_tint : tint;
		vec3 nz = texture(noise_tex, uv * 0.045).rgb;
		float t = clamp(h / max(top_y - base_y, 1.0), 0.0, 1.0);
		vec3 pig = sat(base, 0.90) * 0.92;
		vec3 chalk = mix(pig * 1.06, vec3(0.97, 0.90, 0.74), 0.28);
		vec3 deep = sat(pig, 1.25) * vec3(0.72, 0.64, 0.62);
		col = mix(mix(deep, pig, 0.30), mix(pig, chalk, 0.60), smoothstep(0.05, 0.95, t + (nz.r - 0.5) * 0.35));
		col = mix(col, chalk, smoothstep(0.42, 0.66, nz.b) * (0.40 + wear * 0.35));
		col = mix(col, deep, smoothstep(0.44, 0.68, 1.0 - nz.g) * 0.55);
		float foot = smoothstep(1.7, 0.0, h);
		col = mix(col, sat(col, 0.60) * vec3(0.62, 0.66, 0.58), foot * (0.60 + wear * 0.30)) * 0.96;
	}
	if (an.y < 0.5 && (built < 0.5 || built_inst < 0.5)) {
		float below = roof_d >= 0.0 ? roof_d : top_y - wpos.y;
		float ln = 1.0 - smoothstep(roof_shade_k.x * 0.35, roof_shade_k.x, below);
		float fd = 1.0 - smoothstep(0.0, roof_shade_k.z, below);
		col = mix(col, col * roof_shade_col, max(ln * roof_shade_k.y, fd * fd * roof_shade_k.w) * step(-0.05, below));
	}
	ALBEDO = col * COLOR.rgb;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;",
	"plaster_tex": "
	vec3 an = abs(wnrm);
	bool flat_face = an.y > 0.7;
	vec3 t_dir = flat_face ? vec3(1.0, 0.0, 0.0) : normalize(vec3(an.z, 0.0, an.x));
	vec2 uv = vec2(dot(wpos, t_dir), dot(wpos, flat_face ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0))) * tex_scale;
	float h = wpos.y - base_y;
	vec3 col = ground_h > 0.0 && h < ground_h ? texture(g_col_tex, uv * 1.3).rgb : texture(col_tex, uv).rgb * tint * gain;
	col *= mix(1.0, 0.78, smoothstep(top_y - 1.1, top_y - 0.1, wpos.y));
	ALBEDO = col * COLOR.rgb;
	EMISSION = col * COLOR.rgb * fill;
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;",
	"dressed_stone": "
	vec2 uv = abs(wnrm.y) > 0.7 ? wpos.xz : vec2(wpos.x + wpos.z, wpos.y);
	vec3 n1 = texture(noise_tex, uv * 0.13 + vec2(0.17, 0.41)).rgb;
	vec3 c = col * 0.94 * mix(0.90, 1.07, n1.r);
	if (course > 0.0) {
		float id = floor(ly / course + 0.0001) + piece.y * 3.7 + house_r * 31.0;
		c *= 1.0 + (fract(sin(id * 12.9898) * 43758.5453) - 0.5) * 2.0 * vary;
	}
	c *= mix(vec3(1.0), vec3(0.70, 0.67, 0.60), smoothstep(0.46, 0.68, n1.g) * grime);
	ALBEDO = c * COLOR.rgb;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;",
	"painted_wood": "
	vec3 an = abs(onrm);
	vec2 uv = (an.z >= max(an.x, an.y) ? opos.xy : (an.x > an.y ? opos.zy : vec2(opos.x, opos.z * 3.0))) + seed;
	float blotch = texture(noise_tex, uv * 0.9 + vec2(0.37, 0.11)).g;
	float edge = 1.0 - COLOR.a;
	float w = wear * (0.75 + 0.5 * smoothstep(1.2, 0.0, opos.y)) + edge * wear * 0.9;
	float chip = smoothstep(1.0 - w * 0.9, 1.0 - w * 0.9 + 0.07, blotch + edge * 0.18);
	vec3 col = mix(paint, mix(vec3(dot(paint, vec3(0.333))), vec3(0.8, 0.8, 0.76), 0.25), fade * (0.6 + 0.4 * blotch));
	ALBEDO = mix(col, vec3(0.42), chip) * COLOR.rgb;
	ROUGHNESS = rough;
	SPECULAR = 0.3;",
	"stone_wall": "
	vec3 an = abs(wn);
	vec3 c = texture(col_tex, an.y >= max(an.x, an.z) ? tp.xz : (an.x > an.z ? tp.zy : tp.xy)).rgb;
	const vec3 LUM = vec3(0.2126, 0.7152, 0.0722);
	ALBEDO = COLOR.rgb * mix(1.0, dot(c, LUM) / max(0.001, dot(tex_mean, LUM)), detail);
	ROUGHNESS = rough;
	SPECULAR = 0.25;",
	"roof_tiles": "
	bool is_cap = COLOR.g > 0.1 && COLOR.g < 0.4;
	float cu = UV.x / W;
	float rv = UV.y / L;
	vec2 id = floor(vec2(cu, rv));
	vec2 f = vec2(cu, rv) - id;
	if (COLOR.g > 0.45) { id.y = floor((COLOR.g - 0.5) * 128.0); f.y = clamp(rv - id.y, 0.0, 1.0); }
	float px_u = max(fwidth(cu), 0.001);
	float keep_u = 1.0 - smoothstep(0.45, 1.1, px_u);
	float px_v = fwidth(rv);
	float keep_v = 1.0 - smoothstep(0.45, 1.1, px_v);
	float channel = is_cap ? 0.0 : clamp((f.x - COVER) / px_u + 0.5, 0.0, 1.0) * clamp((1.0 - f.x) / px_u + 0.5, 0.0, 1.0);
	float r = hash(id + vec2(hs * 3.17, hs * 1.31));
	vec3 col = mix(red, mid, smoothstep(0.02, 0.32, r));
	col = mix(col, pale, smoothstep(0.38, 0.66, r));
	col = mix(col, cream, smoothstep(0.72, 0.95, r));
	vec3 avg = mix(mid, pale, 0.42);
	col = mix(col, mix(dark, red, 0.55 + 0.6 * hash(id + vec2(hs * 3.17 + 57.0, hs * 1.31 + 57.0))), channel);
	if (is_cap) { col = mix(mid, pale, 0.25 + 0.5 * r); avg = col; }
	float house = hash(vec2(hs, 2.7));
	col = mix(avg, col, keep_u * keep_v) * mix(0.85, 1.0, house) * 0.95;
	if (house_vary > 0.0) {
		col *= mix(1.0, mix(0.74, 1.14, house), house_vary);
		vec3 grey = vec3(dot(col, vec3(0.34, 0.36, 0.30))) * vec3(1.0, 0.97, 0.93);
		col = mix(col, grey, house_vary * 0.75 * smoothstep(0.55, 0.95, hash(vec2(hs * 1.7 + 5.0, 9.1))));
	}
	for (int ii = 0; ii < isle_n; ii++) {
		if (isle_roof[ii].w > 0.0 && distance(wpos.xz, isle_roof[ii].xy) < isle_roof[ii].z) {
			col = mix(col, vec3(dot(col, vec3(0.34, 0.36, 0.30))) * vec3(1.0, 0.97, 0.93), isle_roof[ii].w);
		}
	}
	float line = 1.0 - smoothstep(0.0, 0.055 + px_v, 1.0 - f.y);
	float ao = is_cap ? 1.0 - 0.45 * line * keep_v : mix(0.80, mix(1.0, 0.50, channel), keep_u) * mix(0.93, 1.0 - 0.62 * line, keep_v);
	if (COLOR.b > 0.75) { col = vec3(0.035, 0.018, 0.010); ao = 1.0; }
	else if (COLOR.b > 0.3) { col = mix(mid, red, 0.5) * 0.8; ao = 1.0; }
	ALBEDO = col * ao * gain;
	ROUGHNESS = 0.88;
	SPECULAR = 0.18;",
	"paving": "
	vec2 uv = wpos.xz * tex_scale;
	vec3 c = texture(col_tex, uv).rgb;
	vec3 m = texture(map_tex, uv).rgb;
	float detail = 1.0 - smoothstep(calm_start, calm_end, length(VERTEX));
	const vec3 LUM = vec3(0.299, 0.587, 0.114);
	float lm = dot(tex_mean, LUM);
	float lc = dot(c, LUM);
	vec3 tex = tint * pow(clamp(lc / lm, 0.25, 1.7), punch) * mix(vec3(1.0), (c / max(lc, 0.004)) / (tex_mean / lm), hue_keep) * (1.0 + (m.g - 0.5) * 2.0 * vary * (1.0 - m.b));
	tex *= mix(1.0, joint_dark, m.b * detail);
	tex = mix(tex, earth_col, smoothstep(1.0 - earth * 2.2, 1.25 - earth * 2.2, m.b) * step(0.001, earth));
	vec3 col = mix(calm_col, tex, clamp(contrast * mix(keep_far, 1.0, detail), 0.0, 1.0));
	vec2 b = texture(noise_tex, wpos.xz * 0.02).rg;
	col *= mix(0.90, 1.08, b.r * 0.65 + b.g * 0.35);
	col = mix(col, col * vec3(1.05, 1.0, 0.92), smoothstep(0.45, 0.8, b.g) * 0.5);
	if (life > 0.5) { col *= mix(vec3(1.0), grime, 0.12) * 0.95; }
	col *= mix(1.0, COLOR.r, vertex_shade);
	ALBEDO = col;
	ROUGHNESS = 0.92;
	SPECULAR = 0.3;",
	"ground": "
	float detail = 1.0 - smoothstep(calm_start, calm_end, length(VERTEX));
	vec3 col = mix(calm_col, texture(col_tex, wpos.xz * tex_scale).rgb * tint, contrast * detail);
	float m1 = texture(noise_tex, wpos.xz * 0.013).r;
	col *= mix(0.90, 1.08, m1);
	ALBEDO = col * mix(vec3(1.0), COLOR.rgb, vertex_shade);
	ROUGHNESS = 0.92;
	SPECULAR = 0.3;",
}

## The open ground: its own words, but further than surf_d the close-up pictures (bumps, heights, the near copies, the pebbles' and the sand's second copies) are not looked up.
static func _far_field(code: String) -> String:
	for x in [
		["float n1 = texture(noise_tex, wp.xz * 0.011).r;", "bool plainer = length(VERTEX) > surf_d;\n\tfloat n1 = texture(noise_tex, wp.xz * 0.011).r;"],
		["= texture(scrub_nh, uv_n).rgb;", "= plainer ? vec3(0.5) : texture(scrub_nh, uv_n).rgb;"],
		["= texture(dry_nh, uv_n).rgb;", "= plainer ? vec3(0.5) : texture(dry_nh, uv_n).rgb;"],
		["w_soil > 0.0 ? texture(soil_nh, uv_n).rgb : vec3(0.5)", "w_soil > 0.0 && !plainer ? texture(soil_nh, uv_n).rgb : vec3(0.5)"],
		["far > 0.0 ? texture(dry_tex, uv_f).rgb : vec3(0.0)", "far > 0.0 || plainer ? texture(dry_tex, uv_f).rgb : vec3(0.0)"],
		["t_scrub = texture(scrub_tex, uv_n).rgb;\n\t\tif (far > 0.0) {", "t_scrub = texture(scrub_tex, plainer ? uv_f : uv_n).rgb;\n\t\tif (far > 0.0 && !plainer) {"],
		["t_dry = mix(texture(dry_tex, uv_n).rgb, dry_f, far * 0.75) / dry_mean;", "t_dry = (plainer ? dry_f : mix(texture(dry_tex, uv_n).rgb, dry_f, far * 0.75)) / dry_mean;"],
		["t_soil = texture(soil_tex, uv_n).rgb;\n\t\tif (far > 0.0) {", "t_soil = texture(soil_tex, plainer ? uv_f : uv_n).rgb;\n\t\tif (far > 0.0 && !plainer) {"],
		["vec3 hg = texture(hill_tex, wp.xz / hill_near).rgb;", "vec3 hg = plainer ? vec3(0.0) : texture(hill_tex, wp.xz / hill_near).rgb;"],
		["hg = mix(hg, hf, 0.22 + 0.4 * far);", "hg = plainer ? hf : mix(hg, hf, 0.22 + 0.4 * far);"],
		["if (pebble_mix > 0.0) {", "if (pebble_mix > 0.0 && !plainer) {"],
		["mix(texture(dry_tex, uv_n * 1.7 + vec2(0.4, 0.1)).rgb, dry_f, far * 0.75) / dry_mean", "(plainer ? dry_f : mix(texture(dry_tex, uv_n * 1.7 + vec2(0.4, 0.1)).rgb, dry_f, far * 0.75)) / dry_mean"],
		["vec3 bp2 = texture(beach_tex,", "vec3 bp2 = plainer ? bp : texture(beach_tex,"],
	]:
		if code.count(x[0]) != 1: print("PC test: surf: NOT AS EXPECTED: the ground's shader has '%s' %d times" % [String(x[0]).left(50), code.count(x[0])])
		code = code.replace(x[0], x[1])
	return code.replace("void vertex()", "global uniform float surf_d;\nvoid vertex()")
