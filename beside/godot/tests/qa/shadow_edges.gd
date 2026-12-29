extends RefCounted
## 29 Dec 2026: what each level of soft shadow edges costs the graphics card, on Godot 4.7.2 (v1.532) and on 4.8 (v1.533), and what could look the same for less. A measuring tool only: nothing is kept.
## "very" (what High asks for) looks 32 times at the shadows' picture for each dot; Godot 4.8 needs about 5 ms more for it than 4.7.2, though the other levels cost the same in both (requests 031, 032).
##   godot --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/shadow_edges.gd [--views=usual,close,high] [--shot=x.jpg] [--short] [--only=word;word]
## How wide an edge is: the light's own blur x the level's width (4 for "very", 3 for the one below, 2 for "as now"). So a lower level with more blur gives an edge as wide, only made of fewer looks (more grain).
## On a shadows' picture half as fine a dot is twice as wide, so half the blur gives the same edge.
const QA := preload("res://tests/qa/qa.gd")

## [name, Godot's level, times the blur, the shadows' picture is this many times smaller]
const STEPS := [
	["very, as High is", 5, 1.0, 1],
	["high: 16 looks", 4, 1.0, 1],
	["as now: 8 looks", 3, 1.0, 1],
	["hard: 1 look", 0, 1.0, 1],
	["A 16 looks, edge as wide as very", 4, 4.0 / 3.0, 1],
	["very, as High is (again)", 5, 1.0, 1],
	["B 8 looks, edge as wide as very", 3, 2.0, 1],
	["C 32 looks, picture half as fine, edge as wide", 5, 0.5, 2],
	["D 16 looks, picture half as fine, edge as wide", 4, 2.0 / 3.0, 2],
	["very, as High is (at the end)", 5, 1.0, 1],
]

var tree: SceneTree
var main
var rid: RID
var short := false
var blur := 1.0                         # times the light's own
var own := {}                           # light -> [its own blur, what it was told]
var map := 0
var wider := 1.0                        # the game draws the edge this much wider itself (29 Dec 2026; taken out here, so that a step always means the same)


func run(m) -> void:
	main = m
	tree = m.get_tree()
	short = QA.has("short")
	var vp: Viewport = m.get_viewport()
	rid = vp.get_viewport_rid()
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	PlotField.spread = true
	vp.disable_3d = short
	for i in 60: await tree.process_frame
	while not m.field._steps.is_empty(): await tree.process_frame
	vp.disable_3d = false
	var Q: Object = load("res://scripts/quality.gd")
	Q.call("ready")
	Q.call("set_level", "high", false)                      # (false: never kept)
	map = int(Q.call("numbers", "shadows").map)
	wider = float(Q.call("numbers", "soft").get("wider", 1.0))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(rid, true)
	RenderingServer.frame_pre_draw.connect(_say_blur)
	if m.field.game_ui: m.field.game_ui.hidden = true
	for u in m.get_children() + m.field.get_children():
		if (u is CanvasLayer or u is CanvasItem) and u.visible: u.visible = false
	print("PC test: edges: %s, %s, Godot %s, window %s, the shadows' picture %d dots wide" % [RenderingServer.get_video_adapter_name(), OS.get_processor_name(), Engine.get_version_info().string, str(DisplayServer.window_get_size()), map])
	var c = m.cam
	var big: int = Towns.ids()[0]
	for t in Towns.ids():
		if Play.families(int(t)) > Play.families(big): big = int(t)
	var well: Vector2 = Towns.book(big).at
	var spot := Vector3(well.x, maxf(0.0, c.ground_h(well.x, well.y)), well.y)
	for vn in QA.arg("views", "usual,close,high").split(","):
		c.set_view({"target": spot, "yaw": 75.0 if vn != "close" else 255.0, "pitch": -36.0, "dist": {"usual": 60.0, "close": 22.0, "high": 120.0}[vn], "fov": 45.0})
		Coin.clock = float(Coin.cfg.rent.every_seconds) * float(QA.arg("at", "0.42"))     # about ten in the morning
		await _view(vn)
	print("PC test: edges: done")
	Engine.time_scale = 1.0
	tree.quit()


func _view(vn: String) -> void:
	Engine.time_scale = 1.0
	Growth.speed = "slow"
	await _measure(0.0 if short else 3.0)                      # (near roofs and grass are laid, the light takes its hour)
	Growth.speed = "paused"
	for i in (4 if short else 40): await tree.process_frame
	Engine.time_scale = 0.0
	RoofTiles.pump(-1.0)
	main.get_viewport().disable_3d = short
	for i in (400 if short else 200): await tree.process_frame
	main.get_viewport().disable_3d = false
	var shot := QA.arg("shot")
	var only := QA.arg("only")
	var steps := STEPS.filter(func(s): return only == "" or Array(only.split(";")).any(func(w): return String(s[0]).contains(w)))
	var got := {}
	var first: Image
	for r in (1 if short else 2):
		var order: Array = steps.duplicate()
		if r == 1: order.reverse()
		for s in order:
			if not short and Time.get_ticks_msec() > 450000:       # (7 and a half minutes from the start)
				print("PC test: edges: %s, round %d | %s | not done: no time left" % [vn, r + 1, s[0]]); continue
			_step(s)
			await _ready_to_time()
			var b := await _measure(0.0 if short else 2.5)
			(got.get_or_add(s[0], []) as Array).append(b)
			var how := {"mean": 0.0, "max": 0.0}
			if r == 0:
				var p := await _photo()
				if first == null: first = p
				how = first.compute_image_metrics(p, false)
				if shot != "" and vn != "high" and not String(s[0]).contains("("):
					p.save_jpg(shot.replace(".jpg", "-%s-%s.jpg" % [vn, String(s[0]).replace(" ", "_").replace(",", "").replace(":", "")]), 0.93)
			print("PC test: edges: %s, round %d | %-46s | card %6.1f ms | picture %6.1f ms | processor's drawing %5.1f ms | looks other by %.2f of 255, %d at most" % [vn, r + 1, s[0], b[1], b[0], b[2], how.mean, how.max])
	_step(STEPS[0])
	var ref := []
	for k in got:
		if String(k).begins_with("very"):
			for b in got[k]: ref.append(b[1])
	ref.sort()
	if ref.is_empty(): return
	print("PC test: edges: TABLE %s | very, as High is: card %.1f ms (%d times, %.1f to %.1f)" % [vn, ref[ref.size() / 2], ref.size(), ref[0], ref[-1]])
	for k in got:
		if String(k).begins_with("very"): continue
		var a := 0.0
		for b in got[k]: a += b[1] / got[k].size()
		print("PC test: edges: TABLE %s | %-46s | card %6.1f ms, against very %+5.1f | the rounds differ by %.1f" % [vn, k, a, a - ref[ref.size() / 2], absf(got[k][0][1] - got[k][-1][1])])


func _step(s: Array) -> void:
	RenderingServer.directional_soft_shadow_filter_set_quality(s[1])
	blur = s[2]
	RenderingServer.directional_shadow_atlas_set_size(map / int(s[3]), bool(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/16_bits")))
	_say_blur()


## The game sets the lights' blur by the hour and the height; this multiplies it, just before each picture.
func _say_blur() -> void:
	for l in [main.sun, main.moon]:
		if not own.has(l) or l.shadow_blur != own[l][1]: own[l] = [l.shadow_blur, 0.0]
		l.shadow_blur = own[l][0] / wider * blur
		own[l][1] = l.shadow_blur


## The usual (middle) picture: [ms, card, the processor's drawing]
func _measure(secs: float) -> Array:
	for i in (3 if short else 5): await tree.process_frame
	var t0 := Time.get_ticks_usec()
	while not short and Time.get_ticks_usec() - t0 < 250000: await tree.process_frame
	var all := []; var gpu := []; var cpu := []
	t0 = Time.get_ticks_usec()
	var t := t0
	while all.size() < (1 if short else 10) or Time.get_ticks_usec() - t0 < secs * 1.0e6:
		await tree.process_frame
		var t2 := Time.get_ticks_usec()
		all.append((t2 - t) / 1000.0); t = t2
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu())
	all.sort(); gpu.sort(); cpu.sort()
	return [all[all.size() / 2], gpu[gpu.size() / 2], cpu[cpu.size() / 2]]


func _photo() -> Image:
	await RenderingServer.frame_post_draw
	var im: Image = main.get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	return im


## Until no more of the card's programs are asked for (at most 15 seconds).
func _ready_to_time() -> void:
	var was := -1
	var calm := 0
	var t0 := Time.get_ticks_msec()
	while calm < (1 if short else 12) and Time.get_ticks_msec() - t0 < 15000:
		await tree.process_frame
		var n := 0
		for k in [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]:
			n += int(Performance.get_monitor(k))
		calm = calm + 1 if n == was else 0
		was = n
