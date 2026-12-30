extends RefCounted
## The same as godot/tests/qa/frozen_minutes.gd, for Adam's own PC: with the picture drawn (--draw), and what the graphics card needs.
## O4 (28 Dec 2026): how long does the game stand still while a grown town is played at 10x? A saved town is played in real frames for so many of its
## own days, with nobody touching it, and every frame over the limit is counted: how long, on the clock and in the game's own computing time, and
## which of the freeze log's parts it was made of. The picture of the island is not drawn, so this is the scripts' share only.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/frozen_minutes.gd [--days=5] [--limit=250] [--fps=20] [--each] [--fine]
## To compare two versions: the same save and the same days, old and new taking turns.
const QA := preload("res://tests/qa/qa.gd")


## The game's own computing time so far, in ms (Linux; elsewhere the clock).
static func _cpu() -> float:
	var f := FileAccess.open("/proc/self/schedstat", FileAccess.READ)
	return float(f.get_line().get_slice(" ", 0)) / 1000000.0 if f != null else Time.get_ticks_usec() / 1000.0


func run(m) -> void:
	var f = m.field
	var tree: SceneTree = m.get_tree()
	if int(QA.arg("days", "5")) in [-7, -8, -9, -10, -11, -12, -13, -14, -15, -16, -17, -18, -19, -20, -21, -22, -23, -24, -25, -29, -30]:         # SURF1 (29 Dec 2026): what the surfaces cost: tests of their own, beside this file: -7 in surf_test.gd, -8 to -10 in surf2_test.gd, -11 (shadow edges) in surf3_test.gd, -12 (the sea chart) in chart_test.gd, so that an older number always measures the same
		var at := QA.arg("shot").get_base_dir().get_base_dir().get_base_dir().path_join({-30: "lands_test.gd", -25: "top20_test.gd", -24: "decor_test.gd", -29: "shademap_test.gd", -7: "surf_test.gd", -11: "surf3_test.gd", -12: "chart_test.gd", -13: "watch_test.gd", -14: "seafast_test.gd", -15: "groundfast_test.gd", -16: "first_test.gd", -17: "split_test.gd", -18: "tools_test.gd", -19: "wait_test.gd", -20: "ways_test.gd", -21: "picture_test.gd", -22: "lightmap_test.gd", -23: "play_test.gd"}.get(int(QA.arg("days", "5")), "surf2_test.gd"))      # (the pictures go to pc-tests/results/NAME/)
		if not FileAccess.file_exists(at):
			print("PC test: surf: NOT DONE: %s is not there" % at)
			tree.quit(); return
		var s := GDScript.new()
		s.source_code = FileAccess.get_file_as_string(at)
		if s.reload() != OK:
			print("PC test: surf: NOT DONE: this version of the game or of Godot does not understand %s" % at.get_file())
			tree.quit(); return
		await s.new().run(m)
		tree.quit()
		return
	if int(QA.arg("days", "5")) == -5:                        # HI1 (28 Dec 2026): what High costs, and the savings all together
		await _together(m)
		tree.quit()
		return
	if int(QA.arg("days", "5")) == -6:                        # FPS1: only 1x, one version against another
		await _only_1x(m)
		tree.quit()
		return
	if int(QA.arg("days", "5")) <= 0:                         # (28 Dec 2026: "days": 0 in a request = one part of the picture off at a time)
		await _parts(m)
		tree.quit()
		return
	m.get_viewport().disable_3d = not QA.has("draw")
	PlotField.spread = true                                    # (as he plays it: a run with flags would do each change in one go, and have nobody in the streets)
	MoversView.on = true
	Growth.speed = "paused"
	for i in 90:                                               # (what a load still has to do is not counted)
		await tree.process_frame
	while not f._steps.is_empty():
		await tree.process_frame
	_level("high")                                             # he plays at High
	print("PC test: %s, %s, window %s, saves in %s" % [RenderingServer.get_video_adapter_name(), OS.get_processor_name(), str(DisplayServer.window_get_size()), OS.get_user_data_dir()])
	if QA.has("draw"):
		RenderingServer.viewport_set_measure_render_time(m.get_viewport().get_viewport_rid(), true)
		for i in 30:
			await tree.process_frame
		m.get_viewport().get_texture().get_image().save_jpg(QA.arg("shot", "user://shot.jpg"), 0.9)
	var gpu := []
	Engine.max_fps = int(QA.arg("fps", "0"))                  # (pictures a second as on a slower computer that has to draw the island as well: 0 = as many as it can)
	FreezeLog.ready()
	FreezeLog.on = true
	var limit := float(QA.arg("limit", "250"))
	FreezeLog.cfg.limit_ms = limit
	FreezeLog.fine_on = QA.has("fine")
	var day0 := int(Records.today)
	var last := day0 + int(QA.arg("days", "5"))
	print("Frozen minutes: day %d to %d, %d houses, %d towns, speed 10x, frames over %.0f ms" % [day0, last, f.plots.houses.size(), Towns.ids().size(), limit])
	Growth.speed = "fastest"
	await tree.process_frame
	var t0 := Time.get_ticks_usec()
	var c0 := _cpu()
	var t := t0
	var c := c0
	var clock0 := Coin.clock
	var n := 0
	var frames := 0
	var over := {150.0: [0, 0.0], 200.0: [0, 0.0], 250.0: [0, 0.0], 300.0: [0, 0.0], 400.0: [0, 0.0], 500.0: [0, 0.0], 1000.0: [0, 0.0]}
	var frozen := 0.0
	var frozen_cpu := 0.0
	var where := {}
	var why := {}
	var quick := []
	FreezeLog.last_line = ""
	var cms := 0.0
	var fine: Dictionary = FreezeLog.fine_parts
	while int(Records.today) < last and Time.get_ticks_usec() - t0 < 1500000000:
		var cms_was := cms                                     # (the log's line for a frame comes at the top of the next one: seen here another frame later)
		var fine_was := fine
		FreezeLog.fine_parts = {}
		await tree.process_frame
		fine = FreezeLog.fine_parts
		var t2 := Time.get_ticks_usec()
		var c2 := _cpu()
		var ms := (t2 - t) / 1000.0
		cms = c2 - c
		t = t2
		c = c2
		frames += 1
		for k in over:
			if ms > k:
				over[k][0] += 1
				over[k][1] += ms
		if ms <= limit:
			quick.append(ms)
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(m.get_viewport().get_viewport_rid()))
		if FreezeLog.last_line != "":
			var parts := FreezeLog.last_line.split(" | ")
			var how := float(parts[3].trim_prefix("FREEZE ").trim_suffix(" ms"))
			n += 1
			frozen += how
			frozen_cpu += cms_was
			for w in parts[6].split(", "):
				if w.begins_with("("):
					break
				var at := w.rfind(" ")
				var name := w.left(at)
				if name.begins_with("waiting)"):
					name = "the rest"
				elif not w.right(-at - 1).is_valid_float():
					continue
				where[name] = float(where.get(name, 0.0)) + float(w.right(-at - 1))
			var cause: String = parts[4].trim_prefix("set off by: ")
			var y: Array = why.get_or_add(cause, [0, 0.0])
			y[0] += 1
			y[1] += how
			if QA.has("each"):
				print("   day %d %.1f  %s | %s | %s%s" % [int(Records.today), Coin.clock, parts[3], parts[4], parts[6].get_slice(", (the graphics", 0).replace("the rest (input, the engine, waiting)", "REST"), ("\n        " + _fine(fine_was)) if FreezeLog.fine_on else ""])
			FreezeLog.last_line = ""
	var secs := (Time.get_ticks_usec() - t0) / 1000000.0
	Growth.speed = "paused"
	quick.sort()
	print("Frozen minutes: %d days in %.0f s (%.0f s of computing), %d frames, a usual one %.1f ms" % [int(Records.today) - day0, secs, (_cpu() - c0) / 1000.0, frames, quick[quick.size() / 2] if not quick.is_empty() else 0.0])
	gpu.sort()
	print("PC test: a usual picture %.1f ms (%.0f a second), the graphics card's share of it %.1f ms" % [quick[quick.size() / 2], 1000.0 / quick[quick.size() / 2], gpu[gpu.size() / 2]])
	print("Frozen minutes: %d freezes over %.0f ms, %.1f s in all = %.2f s for each minute played (%.2f in computing time), %.2f s for each day" % [n, limit, frozen / 1000.0, frozen / 1000.0 / secs * 60.0, frozen_cpu / 1000.0 / secs * 60.0, frozen / 1000.0 / maxf(1.0, int(Records.today) - day0)])
	print("Frozen minutes: at other limits: " + ", ".join(over.keys().map(func(k): return "over %d: %d, %.1f s" % [int(k), over[k][0], over[k][1] / 1000.0])))
	var names := where.keys()
	names.sort_custom(func(a, b): return where[a] > where[b])
	for w in names:
		print("Frozen minutes:   %-44s %6.1f s  %4.1f%%" % [w, where[w] / 1000.0, 100.0 * where[w] / maxf(1.0, frozen)])
	for w in why:
		print("Frozen minutes:   set off by %-60s %3d, %.1f s" % [w, why[w][0], why[w][1] / 1000.0])
	var FL: Script = load("res://scripts/freeze_log.gd")       # (asked by name: a version from before O4 has no such sums)
	if FL.get("usual") is Dictionary and int(FL.get("usual_n")) > 0:
		var U: Dictionary = FL.get("usual")
		var un := U.keys()
		un.sort_custom(func(a, b): return U[a] > U[b])
		print("Frozen minutes: an ordinary picture, in ms: " + ", ".join(un.slice(0, 16).map(func(k): return "%s %.1f" % [k, U[k] / 1000.0 / int(FL.get("usual_n"))])))
	print("Frozen minutes: the town at the end: %d houses, %d families, word %s" % [f.plots.houses.size(), Towns.ids().reduce(func(a, tid): return a + Play.families(tid), 0), str(hash(f.plots.houses.map(func(h): return [h.key, h.get("level", 1), h.get("floors", 0)])))])
	await _at_1x(tree)
	if _level("now"):                                          # (and beside it the same two minutes as the game looks when it is first opened)
		await _at_1x(tree)
	tree.quit()


## The level of Menu, Picture, for this run only (v1.494 on; false = not kept, so his own choice stays). false for an older version.
func _level(l: String) -> bool:
	var Q: Object = load("res://scripts/quality.gd")
	Q.call("ready")
	if not (Q.get("cfg") as Dictionary).has("order"):
		print("PC test: this version has no levels: the picture is as it was then")
		return false
	Q.call("set_level", l, false)
	print("PC test: picture level %s: %s" % [l, str(Q.get("chosen"))])
	return true


## Adam's target (28 Dec 2026): never under 30 pictures a second at 1x in a late town, 40 is better. Two minutes at 1x after the days at 10x.
func _at_1x(tree: SceneTree) -> void:
	Growth.speed = "slow"
	for i in 60:
		await tree.process_frame
	var all := []
	var card := []                                             # (28 Dec 2026: the graphics card's own share at 1x too)
	var rid := tree.root.get_viewport_rid()
	var t0 := Time.get_ticks_usec()
	var t := t0
	while Time.get_ticks_usec() - t0 < int(float(QA.arg("slow", "120")) * 1000000.0):
		await tree.process_frame
		var t2 := Time.get_ticks_usec()
		all.append((t2 - t) / 1000.0)
		card.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		t = t2
	card.sort()
	print("PC test: at 1x: the graphics card's own share: a usual picture %.1f ms, 1 in 10 over %.1f ms" % [card[card.size() / 2], card[card.size() * 9 / 10]])
	Growth.speed = "paused"
	all.sort()
	var under := all.filter(func(ms): return ms > 33.4).size()
	print("PC test: at 1x: a usual picture %.1f ms (%.0f a second), 1 in 10 over %.1f ms, 1 in 100 over %.1f ms, longest %.0f ms, %.0f of 100 pictures slower than 30 a second" % [
		all[all.size() / 2], 1000.0 / all[all.size() / 2], all[all.size() * 9 / 10], all[all.size() * 99 / 100], all[-1], 100.0 * under / all.size()])


static func _fine(parts: Dictionary) -> String:
	var names := parts.keys().filter(func(k): return int(parts[k]) > 8000)
	names.sort_custom(func(a, b): return int(parts[a]) > int(parts[b]))
	return ", ".join(names.map(func(k): return "%s %d" % [str(k).strip_edges(), int(parts[k]) / 1000]))


# ---- One part of the picture off at a time ("days": 0 in a request; O15, 28 Dec 2026) ----
# The same standing view at ten in the morning, first at 1x, then in a pause (so that the shadows stay), the picture as fast as it will go. Each switch is on for a few seconds, and just before it everything is as it always is: what
# counts is the difference between the two. Switches of this script only: nothing in the game is changed, and nothing is kept.
var _hold := Callable()          # what has to be said again before every picture, because the game sets it itself (the soft dark in corners, what is seen from far)

func _parts(m) -> void:
	var tree: SceneTree = m.get_tree()
	var vp: Viewport = m.get_viewport()
	var rid := vp.get_viewport_rid()
	var draw := DisplayServer.get_name() != "headless"
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(rid, true)
	RenderingServer.frame_pre_draw.connect(func(): if _hold.is_valid(): _hold.call())
	var quick := QA.has("counts")
	vp.disable_3d = quick
	for i in 60: await tree.process_frame
	while not m.field._steps.is_empty(): await tree.process_frame
	vp.disable_3d = false
	var Q0: Object = load("res://scripts/quality.gd")
	print("PC test: parts: %s, %s, window %s, picture setting '%s': drawn at %.2f, smoothing %d, renderer %s" % [RenderingServer.get_video_adapter_name(), OS.get_processor_name(),
		str(DisplayServer.window_get_size()), str(Q0.get("chosen")), vp.scaling_3d_scale, [0, 2, 4, 8][vp.msaa_3d], RenderingServer.get_current_rendering_method()])
	var c = m.cam
	var big: int = Towns.ids()[0]                              # the same spot in every town: the well of the biggest one
	for t in Towns.ids():
		if Play.families(int(t)) > Play.families(big): big = int(t)
	var well: Vector2 = Towns.book(big).at
	var at := {"target": [well.x, 0.0, well.y], "yaw": deg_to_rad(75.0)}
	# --view=x,z,dist,pitch(degrees),yaw(degrees): another spot than the one the game was saved at
	if QA.arg("view") != "":
		var v: PackedStringArray = QA.arg("view").split(",")
		at = {"target": [float(v[0]), c.ground_h(float(v[0]), float(v[1])), float(v[1])], "yaw": deg_to_rad(float(v[4])), "pitch": deg_to_rad(float(v[3])), "dist": float(v[2])}
	var list := _switches(m)
	var heavy := func(x) -> bool: return str(x[0]) in ["LEVEL high", "SET shadows: fine", "SET size: full", "SET edges: fine"]
	list = list.filter(func(x): return not heavy.call(x)) + list.filter(heavy)      # (they need the most video memory: last)
	list = list.slice(0, int(QA.arg("rows", "999")))          # (a quick look that it runs)
	var views := {"usual": 60.0, "close": 22.0, "high": 120.0}
	var secs := float(QA.arg("secs", "2.0"))
	for vn in QA.arg("views", "usual,close,high").split(","):
		var tx: float = at.target[0]; var tz: float = at.target[2]
		c.set_view({"target": Vector3(tx, maxf(0.0, c.ground_h(tx, tz)), tz), "yaw": rad_to_deg(at.yaw), "pitch": -36.0, "dist": views[vn], "fov": 45.0})
		Coin.clock = float(Coin.cfg.rent.every_seconds) * 0.42     # about ten in the morning, for every view: the sun and its shadows stay where they are
		Growth.speed = "slow"
		var run1 := await _measure(tree, rid, 6.0)
		print("PC test: parts: %s view, at 1x: a picture %.1f ms, the card %.1f ms, the processor's drawing %.1f ms; %d things drawn, %d calls, %dk triangles" % ([vn] + run1.slice(0, 6)))
		Growth.speed = "paused"                                    # (the switches in a pause: the same picture every time, and the hour stays)
		if draw: vp.get_texture().get_image().save_jpg(QA.arg("shot", "user://shot.jpg").replace(".jpg", "-%s.jpg" % vn), 0.88)
		var got := {}
		var base := await _measure(tree, rid, secs)
		for r in int(QA.arg("rounds", "2")) if vn == "usual" else 1:
			for s in list:
				if not quick and Time.get_ticks_msec() > 38 * 60000:      # (run.ps1 stops a run after 45 minutes: rather end by itself)
					print("PC test: parts: %s row | %s | not done: no time left" % [vn, s[0]]); continue
				_hold = Callable()
				if quick and (String(s[0]).begins_with("edges") or String(s[0]).begins_with("shadow edges") or String(s[0]).begins_with("made larger") or String(s[0]).begins_with("shadow picture")): continue
				var a := base if quick else await _measure(tree, rid, secs)
				s[1].call()
				if s.size() > 3 and s[3]: _hold = s[1]
				var settle: int = s[4] if s.size() > 4 else 6          # (grass and roofs are laid a few a picture)
				var b := await _measure(tree, rid, secs, settle)
				_hold = Callable()
				if QA.has("counts"): print("parts: %s %s" % [s[0], b])
				s[2].call()
				if settle > 6:
					for i in (3 if quick else settle): await tree.process_frame
				(got.get_or_add(s[0], []) as Array).append([a, b])
				print("PC test: parts: %s row | %s | card %.1f -> %.1f ms | picture %.1f -> %.1f ms | video memory %d MB" % [vn, s[0], a[1], b[1], a[0], b[0], b[6]])      # (at once: should a heavy one bring the game down, what was measured before it is kept)
			var one := await _measure(tree, rid, 3.0)
			print("PC test: parts: %s view, as it is: a picture %.1f ms, the card %.1f ms, the processor's drawing %.1f ms; %d things drawn, %d calls, %dk triangles" % ([vn] + one.slice(0, 6)))
			var sh := []
			for ty in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
				for inf in [RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME]:
					sh.append(RenderingServer.viewport_get_render_info(rid, ty, inf) / (1000 if inf == RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME else 1))
			print("PC test: parts: %s view: seen %d things in %d calls, %dk triangles; for the shadows %d things in %d calls, %dk triangles" % ([vn] + sh))
		var rows := []
		for k in got:
			var d := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]; var g := []
			for q in got[k]:
				for i in 6: d[i] += (q[0][i] - q[1][i]) / got[k].size()
				g.append("%.1f" % (q[0][1] - q[1][1]))
			rows.append([d[1], k, d, g, got[k][0][1]])
		rows.sort_custom(func(x, y): return x[0] > y[0])
		for w in rows:
			print("PC test: parts: %s | %-52s | card %+6.1f ms (%s) | picture %+6.1f ms | processor %+5.1f ms | things %+d, calls %+d, triangles %+dk" % [vn, w[1], -w[2][1], ", ".join(w[3]), -w[2][0], -w[2][2],
				-w[2][3], -w[2][4], -w[2][5]])
	Growth.speed = "paused"
	print("PC test: parts: his own choice is untouched: %s" % ("nothing is kept in this folder" if not FileAccess.file_exists("user://graphics.json") else FileAccess.get_file_as_string("user://graphics.json").strip_edges()))
	print("PC test: parts: done")
	await tree.create_timer(1.0).timeout                       # (what was printed is written)
	OS.kill(OS.get_process_id())                               # ended at once: after so much switching Godot itself falls over when it tidies up (seen here: "indexing did not unpair geometries from light")

## The usual (middle) picture over some seconds, after a short wait for the change to be through: [ms, card ms, processor's drawing ms, things, calls, thousand triangles].
func _measure(tree: SceneTree, rid: RID, secs: float, settle := 6) -> Array:
	var t0 := Time.get_ticks_usec()
	var n := 0
	var quick := QA.has("counts")                              # (--counts: only what is drawn, for a machine without a graphics card)
	while n < (2 if quick else settle) or not quick and Time.get_ticks_usec() - t0 < 700000:
		await tree.process_frame
		n += 1
	var all := []; var gpu := []; var cpu := []
	t0 = Time.get_ticks_usec()
	var t := t0
	while all.size() < (1 if quick else 8) or not quick and Time.get_ticks_usec() - t0 < secs * 1e6:
		await tree.process_frame
		var t2 := Time.get_ticks_usec()
		all.append((t2 - t) / 1000.0); t = t2
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu())
	all.sort(); gpu.sort(); cpu.sort()
	return [all[all.size() / 2], gpu[gpu.size() / 2], cpu[cpu.size() / 2], int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)) / 1000,
		int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / 1048576]

## [what, on, off] or [what, on, off, true]: said again before every picture.
func _switches(m) -> Array:
	var vp: Viewport = m.get_viewport()
	var env: Environment = m.env
	var out := []
	# From v1.494 on: what he can choose himself in Menu, Picture (scripts/quality.gd): the levels, then each single thing alone, everything else "as now". Asked
	# through the script's own object, so that this file also loads with older versions, which have no set_one.
	var Q: Object = load("res://scripts/quality.gd")
	Q.call("ready")
	var qc: Dictionary = Q.get("cfg")
	var own := qc.has("order") and qc.has("settings")
	# He plays at High (28 Dec 2026), so everything starts from there and goes down ("days": 0). "days": -1 = starts from "as now" (as request 010).
	# false = never kept: what he has chosen for himself (user://picture.json) is not touched.
	var from := "now" if int(QA.arg("days", "0")) < 0 else "high"
	if own:
		Q.call("set_level", from, false)
		var at: Dictionary = qc.levels[from].get("set", {})
		print("PC test: parts: everything starts from the level %s: %s" % [from, str(Q.get("chosen"))])
		out.append(["(nothing changed: how far two equal measurings differ)", func(): pass, func(): pass])
		for lv in qc.levels:
			if lv != from: out.append(["LEVEL %s" % lv, func(): Q.call("set_level", lv, false), func(): Q.call("set_level", from, false), false, 45])
		for k in qc.order:
			if k in qc.aside: continue
			var mine: String = at.get(k, "now")
			for ch in qc.settings[k].choices:
				if ch != mine: out.append(["SET %s: %s" % [k, ch], func(): Q.call("set_one", k, ch, false), func(): Q.call("set_one", k, mine, false), false, 45])
	var ms := vp.msaa_3d; var sc := vp.scaling_3d_scale; var mo := vp.scaling_3d_mode
	var size := int(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size"))
	var filt := int(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality"))
	# the settings
	if not own: out.append(["(nothing changed: how far two equal measurings differ)", func(): pass, func(): pass])
	out.append(["edges smoothed 4 times", func(): vp.msaa_3d = Viewport.MSAA_4X, func(): vp.msaa_3d = ms])
	out.append(["edges smoothed 2 times", func(): vp.msaa_3d = Viewport.MSAA_2X, func(): vp.msaa_3d = ms])
	out.append(["edges not smoothed", func(): vp.msaa_3d = Viewport.MSAA_DISABLED, func(): vp.msaa_3d = ms])
	for x in [1.0, 0.85, 0.67, 0.5]:
		out.append(["drawn at %d%% size" % int(x * 100), func(): vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if x < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR; vp.scaling_3d_scale = x,
			func(): vp.scaling_3d_mode = mo; vp.scaling_3d_scale = sc])
	out.append(["made larger the plain way, not sharpened", func(): vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR, func(): vp.scaling_3d_mode = mo])
	out.append(["shadow picture 2048, not %d" % size, func(): RenderingServer.directional_shadow_atlas_set_size(2048, true), func(): RenderingServer.directional_shadow_atlas_set_size(size, true)])
	out.append(["shadow edges: filter 1, not %d" % filt, func(): RenderingServer.directional_soft_shadow_filter_set_quality(1), func(): RenderingServer.directional_soft_shadow_filter_set_quality(filt)])
	out.append(["shadow edges: hard", func(): RenderingServer.directional_soft_shadow_filter_set_quality(0), func(): RenderingServer.directional_soft_shadow_filter_set_quality(filt)])
	var lights: Array = m.get_children().filter(func(n): return n is DirectionalLight3D and n.shadow_enabled)
	out.append(["no shadows at all", func(): for l in lights: l.shadow_enabled = false, func(): for l in lights: l.shadow_enabled = true, true])
	var modes: Array = lights.map(func(l): return l.directional_shadow_mode)
	out.append(["shadows in 2 rings, not 4", func(): for l in lights: l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
		func(): for i in lights.size(): lights[i].directional_shadow_mode = modes[i], true])
	# the screen effects, one by one
	for e in [["the soft dark in corners", "ssao_enabled"], ["the glow", "glow_enabled"], ["the colour grading", "adjustment_enabled"], ["the haze", "fog_enabled"]]:
		var was: bool = env.get(e[1])
		out.append(["off: %s%s" % [e[0], "" if was else " (is off here already)"], func(): env.set(e[1], false), func(): env.set(e[1], was), true])
	var ui: Array = m.get_children().filter(func(n): return (n is CanvasLayer or n is Control) and n.visible)
	out.append(["off: the panels and writing", func(): for u in ui: u.visible = false, func(): for u in ui: u.visible = true])
	# the parts of the island and the town
	var lod := vp.mesh_lod_threshold
	out.append(["simpler shapes sooner (4 dots, not %d)" % int(lod), func(): vp.mesh_lod_threshold = 4.0, func(): vp.mesh_lod_threshold = lod])
	if own:                                                    # (what his own settings do already is not asked twice)
		out = out.filter(func(x): return not ["edges ", "shadow picture", "shadow edges", "no shadows", "drawn at 100", "drawn at 67", "drawn at 50", "off: the soft dark", "off: the glow"].any(func(w): return str(x[0]).begins_with(w)))
	var top := {}
	for n in m.get_children():
		if n is Node3D and not (n is Light3D or n is Camera3D):
			top[_part_of(n)] = top.get(_part_of(n), []) + [n]
	for q in m.field.get_children():
		if q is Node3D:
			var k := "figures and animals on the way" if q is MoversView else "boats on the way" if String(q.name).contains("Boat") else "the town besides its houses (stalls, plants, jetties, walls)"
			top[k] = top.get(k, []) + [q]
	top.erase("field")
	for k in top:
		_part(out, "off: " + k, top[k])
	var grey := StandardMaterial3D.new(); grey.albedo_color = Color(0.4, 0.5, 0.55); grey.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for k in ["the sea", "the ground"]:
		var ge: Array = _all_in(top.get(k, []))
		var paint: Array = ge.map(func(g): return g.material_override)      # (HI1, 28 Dec 2026: the sea's paint lies there. Until now it was set to null afterwards, and in tests 010 and 012 the sea was a blank sheet from then on)
		out.append(["in plain grey: %s" % k, func(): for g in ge: if is_instance_valid(g): g.material_override = grey, func(): for i in ge.size(): if is_instance_valid(ge[i]): ge[i].material_override = paint[i]])
	var small := _all_in(top.get("the houses", [])).filter(func(g): var b: Vector3 = g.get_aabb().size * g.global_basis.get_scale(); return maxf(b.x, maxf(b.y, b.z)) < 1.6)
	_part(out, "off: small parts of the houses (under 1.6 m: %d)" % small.size(), small)
	for k in [["small parts of the houses", small], ["trees", _all_in(top.get("the trees", []))], ["ground plants and grass", _all_in(top.get("ground plants and grass", []))], ["the houses", _all_in(top.get("the houses", []))], ["rocks and cliffs", _all_in(top.get("rocks and cliffs", []))]]:
		var cast: Array = k[1].filter(func(g): return g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		var had: Array = cast.map(func(g): return g.cast_shadow)
		out.append(["without shadow: %s (%d)" % [k[0], cast.size()], func(): for g in cast: if is_instance_valid(g): g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
			func(): for i in cast.size(): if is_instance_valid(cast[i]): cast[i].cast_shadow = had[i]])
	var every := []
	for k in top: every += top[k]
	_part(out, "off: everything (what is left is the sky and the screen effects)", every)
	return out

# ---- HI1 (28 Dec 2026): High as he plays it, the savings of test 012 all together, and those nobody should see ("days": -5) ----
# Each row: High, then High with something changed, a few seconds each, in a pause: card, picture, the processor's drawing, and how different the two pictures are (0 to 255; the sea stands still in a pause).
# At the end the clock runs at 1x, half a minute for each of four pictures.
var _do := {}                                                  # what can be changed: name -> [on, off, said again before every picture]
var _now := []

func _say_again() -> void:
	for k in _now:
		if _do[k].size() > 2 and _do[k][2]: _do[k][0].call()

func _with(list: Array) -> void:
	for k in _now.duplicate():
		if not k in list:
			_do[k][1].call(); _now.erase(k)
	for k in list:
		if not k in _now:
			_do[k][0].call(); _now.append(k)

func _ready_together(m) -> void:
	var vp: Viewport = m.get_viewport()
	var env: Environment = m.env
	var Q: Object = load("res://scripts/quality.gd")
	Q.call("ready")
	Q.call("set_level", "high", false)
	var high: Dictionary = (Q.get("cfg") as Dictionary).levels.high.set
	for x in [["corners off", "corners", "off"], ["shadow edges as now", "soft", "now"], ["shadows as now", "shadows", "now"], ["small things as now", "small", "now"], ["small things nearer", "small", "less"], ["smooth edges as now", "edges", "now"], ["sea plain", "sea", "plain"]]:
		_do[x[0]] = [func(): Q.call("set_one", x[1], x[2], false), func(): Q.call("set_one", x[1], high.get(x[1], "now"), false)]
	_do["LEVEL now"] = [func(): Q.call("set_level", "now", false), func(): Q.call("set_level", "high", false)]
	var lod := float(Q.call("numbers", "small").shapes)
	for d in [1.0, 2.0, 4.0]:
		_do["shapes %d" % int(d)] = [func(): vp.mesh_lod_threshold = d, func(): vp.mesh_lod_threshold = lod, true]
	_do["corners half the work"] = [func(): RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, true, 0.5, 1, 50.0, 300.0), func(): RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM, true, 0.5, 2, 50.0, 300.0)]
	_do["no first painting"] = [func(): ProjectSettings.set_setting("rendering/driver/depth_prepass/enable", false), func(): ProjectSettings.set_setting("rendering/driver/depth_prepass/enable", true)]
	# seen by nobody
	if ResourceLoader.exists("res://scripts/first_pass.gd"):
		var F: Object = load("res://scripts/first_pass.gd")
		F.call("set_on", false)                                # High as he has it today: without the new saving
		_do["worked out once"] = [func(): F.call("set_on", true), func(): F.call("set_on", false)]
	var sea: Material = m.valley_water
	var land: Material = m.field_mat
	_do["land before sea"] = [func(): land.render_priority = 1; sea.render_priority = 2, func(): land.render_priority = 0; sea.render_priority = 0]
	var P: Object = load("res://scripts/less_painting.gd")
	P.call("ready")
	if (P.get("cfg") as Dictionary).has("boats"):
		P.get("cfg").boats.on = false
		_do["only boats in view"] = [func(): P.get("cfg").boats.on = true, func(): P.get("cfg").boats.on = false]
	var hide := Node3D.new(); hide.name = "Hiders"
	var blocks := _blockers(m, hide)
	m.add_child(hide)
	print("PC test: together: %d houses and the hills as blockers" % blocks)
	_do["hidden things left out"] = [func(): hide.visible = true; vp.use_occlusion_culling = true, func(): vp.use_occlusion_culling = false; hide.visible = false]
	hide.visible = false
	var parts := []
	for g in _all_in([m]):
		if (g is MeshInstance3D or g is MultiMeshInstance3D) and g.lod_bias == 1.0:
			var me: Mesh = g.mesh if g is MeshInstance3D else (g.multimesh.mesh if g.multimesh else null)
			if me != null and ["shutter_", "window_", "windowsmall_", "windowtiny_", "door_", "SeaRock"].any(func(w): return me.resource_name.begins_with(w) or w == "SeaRock" and me.resource_name.contains(w)): parts.append(g)
	print("PC test: together: %d shutters, walls and sea rocks" % parts.size())
	_do["shutters and walls simpler sooner"] = [func(): for g in parts: if is_instance_valid(g): g.lod_bias = 0.25, func(): for g in parts: if is_instance_valid(g): g.lod_bias = 1.0]
	var parts4 := parts.filter(func(g): return true)
	for g in _all_in([m]):
		if (g is MeshInstance3D or g is MultiMeshInstance3D) and g.lod_bias == 1.0 and not g in parts4:
			var me: Mesh = g.mesh if g is MeshInstance3D else (g.multimesh.mesh if g.multimesh else null)
			if me != null and me.resource_name.contains("trim_"): parts4.append(g)
	_do["house parts simpler, trees whole"] = [func(): for g in parts4: if is_instance_valid(g): g.lod_bias = 0.125, func(): for g in parts4: if is_instance_valid(g): g.lod_bias = 1.0]
	_do["trees whole"] = [func(): vp.mesh_lod_threshold = lod, func(): pass]                      # ("small things as now" brings simpler shapes for everything along: not here)
	# only to know
	var see: Array = m.get_children().filter(func(n): return n is Node3D and _part_of(n) == "the sea")
	_do["sea off"] = [func(): for n in see: n.visible = false, func(): for n in see: n.visible = true, true]
	_do["one sun, no fill lights"] = [func(): m.fill.visible = false; m.bounce.visible = false, func(): m.fill.visible = true; m.bounce.visible = true, true]
	var tilt := CameraAttributesPractical.new()
	tilt.dof_blur_far_enabled = true; tilt.dof_blur_near_enabled = true; tilt.dof_blur_amount = 0.06
	var had: CameraAttributes = m.cam.attributes
	_do["tilt-shift"] = [func():
		var d: float = m.cam.global_position.distance_to(m.cam.cur_target)
		tilt.dof_blur_far_distance = d * 1.25; tilt.dof_blur_far_transition = d * 0.8; tilt.dof_blur_near_distance = d * 0.8; tilt.dof_blur_near_transition = d * 0.5
		m.cam.attributes = tilt, func(): m.cam.attributes = had]

## Simple blockers: each house's walls as plain upright sheets a little inside them, and the hills as their own far, lower shape.
func _blockers(m, into: Node3D) -> int:
	var n := 0
	var hv := PackedVector3Array(); var hx := PackedInt32Array()
	for c in _houses(m):
		var at := []; var top := 0.0
		for w in c.get_children():
			if w is Node3D and String(w.name).begins_with("Wall") and not w is MeshInstance3D:
				at.append(w)
				for p in _all_in([w]):
					if p is MeshInstance3D and p.mesh != null and String(p.mesh.resource_name).ends_with("_Wall"):
						top = maxf(top, (w.global_transform.affine_inverse() * p.global_transform * p.get_aabb()).end.y)
		if at.size() < 3 or top < 2.0: continue
		var mid := Vector3.ZERO
		for w in at: mid += w.global_position / at.size()
		for i in at.size():
			var a: Vector3 = at[i].global_position; var b: Vector3 = at[(i + 1) % at.size()].global_position
			var inw: Vector3 = -at[i].global_basis.z.normalized() * 0.35
			var al := (b - a).normalized() * 0.35
			var k := hv.size()
			for q in [a + inw + al, b + inw - al]:
				hv.append(q + Vector3(0, 0.2, 0)); hv.append(q + Vector3(0, top - 0.3, 0))
			hx.append_array([k, k + 1, k + 3, k, k + 3, k + 2])
		n += 1
	if n > 0:
		var ho := OccluderInstance3D.new(); var hs := ArrayOccluder3D.new()
		hs.set_arrays(hv, hx); ho.occluder = hs; into.add_child(ho)
	for g in m.get_children():
		if not String(g.name).begins_with("IslandFar"): continue
		var v := PackedVector3Array(); var ix := PackedInt32Array()
		for t in _all_in([g]):
			if not (t is MeshInstance3D and t.mesh != null): continue
			for i in t.mesh.get_surface_count():
				var a: Array = t.mesh.surface_get_arrays(i)
				var at := v.size(); var tr: Transform3D = t.global_transform
				for p in a[Mesh.ARRAY_VERTEX]: v.append(tr * p - Vector3(0, 0.8, 0))
				for k in a[Mesh.ARRAY_INDEX]: ix.append(at + k)
		if v.is_empty(): continue
		var o := OccluderInstance3D.new(); var s := ArrayOccluder3D.new()
		s.set_arrays(v, ix); o.occluder = s; into.add_child(o)
		print("PC test: together: hills of %s: %d triangles" % [g.name, ix.size() / 3])
	return n

static func _houses(n: Node) -> Array:
	var out := []
	for c in n.get_children():
		if c is Node3D and c.has_node("Wall0"): out.append(c)
		else: out += _houses(c)
	return out

func _photo(m) -> Image:
	await RenderingServer.frame_post_draw
	return m.get_viewport().get_texture().get_image()

func _together(m) -> void:
	var tree: SceneTree = m.get_tree()
	var vp: Viewport = m.get_viewport()
	var rid := vp.get_viewport_rid()
	var quick := QA.has("counts")
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(rid, true)
	RenderingServer.frame_pre_draw.connect(_say_again)
	vp.disable_3d = quick
	for i in 60: await tree.process_frame
	while not m.field._steps.is_empty(): await tree.process_frame
	vp.disable_3d = false
	var c = m.cam
	var his := {"target": c.cur_target, "yaw": rad_to_deg(c.cur_yaw), "pitch": rad_to_deg(c.cur_pitch), "dist": c.cur_dist, "fov": c.fov}
	_ready_together(m)
	print("PC test: together: %s, %s, window %s, High drawn at %.2f, smoothing %d" % [RenderingServer.get_video_adapter_name(), OS.get_processor_name(), str(DisplayServer.window_get_size()), vp.scaling_3d_scale, [0, 2, 4, 8][vp.msaa_3d]])
	var unseen: Array = ["worked out once", "land before sea", "only boats in view", "shutters and walls simpler sooner"].filter(func(k): return _do.has(k))
	var un12: Array = unseen.filter(func(k): return k != "shutters and walls simpler sooner")      # (4 dots do that already)
	var t12 := ["corners off", "shadow edges as now", "shadows as now", "small things as now", "shapes 4"]
	var offer := ["shadow edges as now", "shadows as now", "small things as now", "trees whole", "house parts simpler, trees whole"]
	var offer_a: Array = ["corners off"] + offer
	var offer_b: Array = ["corners half the work"] + offer
	var rows := [
		["(nothing changed)", []],
		["LEVEL now", ["LEVEL now"]],
		["unseen: heavy materials worked out once", ["worked out once"]],
		["unseen: land painted before sea", ["land before sea"]],
		["unseen: sea asks only boats in view", ["only boats in view"]],
		["unseen: shutters, walls and sea rocks go to simpler shapes sooner", ["shutters and walls simpler sooner"]],
		["unseen: all four", unseen],
		["unseen: hidden things left out", ["hidden things left out"]],
		["012: all five together", t12],
		["012 all five + unseen", t12 + un12],
		["012 all five + unseen + hidden left out", t12 + un12 + ["hidden things left out"]],
		["012 all five + no first painting", t12 + ["no first painting"]],
		["offer A: 012 with trees kept whole + unseen", offer_a + un12],
		["offer B: the same, corners stay but half the work", offer_b + un12],
		["house parts simpler, trees whole", ["house parts simpler, trees whole"]],
		["things and people as now, trees whole", ["small things as now", "trees whole"]],
		["corners off", ["corners off"]],
		["corners half the work", ["corners half the work"]],
		["shapes 4", ["shapes 4"]],
		["to know: sea off", ["sea off"]], ["to know: sea plain", ["sea plain"]],
		["to know: a simple tilt-shift", ["tilt-shift"]],
	]
	rows = rows.filter(func(r): return r[1].all(func(k): return _do.has(k)))
	if QA.arg("only") != "": rows = rows.filter(func(r): return Array(QA.arg("only").split(";")).any(func(w): return String(r[0]).contains(w)))
	var big: int = Towns.ids()[0]
	for t in Towns.ids():
		if Play.families(int(t)) > Play.families(big): big = int(t)
	var well: Vector2 = Towns.book(big).at
	var spot := Vector3(well.x, maxf(0.0, c.ground_h(well.x, well.y)), well.y)
	var few: bool = Play.families(big) > 0 and Towns.ids().reduce(func(a, t): return a + Play.families(int(t)), 0) > 200      # (the made towns: two views)
	var views := {"his": his}
	for v in [["usual", -36.0, 60.0], ["low", -14.0, 45.0], ["close", -36.0, 22.0], ["high", -36.0, 120.0]]:
		if not few or v[0] in ["usual"]: views[v[0]] = {"target": spot, "yaw": 75.0, "pitch": v[1], "dist": v[2], "fov": 45.0}
	if QA.arg("views") != "":
		for v in views.keys():
			if not v in QA.arg("views").split(","): views.erase(v)
	var secs := float(QA.arg("secs", "1.5"))
	var main_rows := rows.filter(func(r): return String(r[0]).begins_with("(") or String(r[0]).begins_with("unseen: all") or String(r[0]).begins_with("unseen: hidden") or String(r[0]).begins_with("012") or String(r[0]).begins_with("offer") or r[0] == "to know: sea off")
	for vn in views:
		c.set_view(views[vn])
		Coin.clock = float(Coin.cfg.rent.every_seconds) * 0.42     # about ten in the morning
		Growth.speed = "slow"
		_with([])
		var run1 := await _measure(tree, rid, 4.0, 40)
		Growth.speed = "paused"
		print("PC test: together: %s view, High at 1x: a picture %.1f ms, the card %.1f ms, the processor's drawing %.1f ms; %d things, %d calls, %dk triangles" % ([vn] + run1.slice(0, 6)))
		for i in (3 if quick else 40): await tree.process_frame        # (the sea comes to rest)
		for r in (rows if quick or not few and vn in ["his", "usual"] else main_rows):
			if not quick and Time.get_ticks_msec() > 25 * 60000: print("PC test: together: %s | %s | not done: no time left" % [vn, r[0]]); continue
			_with([])
			var a := await _measure(tree, rid, secs, 20)
			var p0: Image = await _photo(m)
			_with(r[1])
			var b := await _measure(tree, rid, secs, 45)
			var p1: Image = await _photo(m)
			var how: Dictionary = p0.compute_image_metrics(p1, false)
			print("PC test: together: %s | %-70s | card %5.1f -> %5.1f ms (%+.1f) | picture %5.1f -> %5.1f ms | processor's drawing %+.1f ms | things %+d, calls %+d, triangles %+dk | differs by %.2f of 255 on average, %d at most" % [
				vn, r[0], a[1], b[1], b[1] - a[1], a[0], b[0], b[2] - a[2], b[3] - a[3], b[4] - a[4], b[5] - a[5], how.mean, how.max])
			if QA.arg("shot") != "" and (r[0] in ["(nothing changed)", "unseen: all four", "012 all five + unseen", "offer A: 012 with trees kept whole + unseen", "offer B: the same, corners stay but half the work"] or QA.has("all")):
				p1.save_jpg(QA.arg("shot").replace(".jpg", "-%s-%s.jpg" % [vn, String(r[0]).left(14).replace(" ", "_").replace(":", "").replace("(", "").replace("+", "")]), 0.9)
	# the clock runs, at his own view (the first one)
	c.set_view(his)
	Growth.speed = "slow"
	for r in [["High as today", []], ["High, unseen savings", unseen], ["High, 012 all five + unseen", t12 + un12], ["High, offer A + unseen", offer_a + un12]]:
		if quick or not r[1].all(func(k): return _do.has(k)): continue
		_with(r[1])
		for i in 60: await tree.process_frame
		await _run_1x(tree, rid, 30.0, "together: at 1x, his view | %s" % r[0])
	Growth.speed = "paused"
	print("PC test: together: done")
	await tree.create_timer(1.0).timeout
	OS.kill(OS.get_process_id())

func _run_1x(tree: SceneTree, rid: RID, secs: float, what: String) -> void:
	var all := []; var card := []; var cpu := []
	var t0 := Time.get_ticks_usec(); var t := t0
	while Time.get_ticks_usec() - t0 < int(secs * 1e6):
		await tree.process_frame
		var t2 := Time.get_ticks_usec()
		all.append((t2 - t) / 1000.0); t = t2
		card.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu())
	var n := all.size()
	var under := all.filter(func(ms): return ms > 33.4).size()
	all.sort(); card.sort(); cpu.sort()
	print("PC test: %s | a usual picture %.1f ms (%.0f a second), 1 in 10 over %.1f, 1 in 100 over %.1f, longest %.0f | the card %.1f ms, 1 in 10 over %.1f | the processor's drawing %.1f ms | %.0f of 100 slower than 30 a second" % [
		what, all[n / 2], 1000.0 / all[n / 2], all[n * 9 / 10], all[n * 99 / 100], all[-1], card[n / 2], card[n * 9 / 10], cpu[n / 2], 100.0 * under / n])

## "days": -6. The same save at 1x, right after loading, once it has settled, then with the card's work taken away (what the processor alone needs).
func _only_1x(m) -> void:
	var tree: SceneTree = m.get_tree()
	var rid := tree.root.get_viewport_rid()
	Play.cfg["autosave"] = false
	RenderingServer.viewport_set_measure_render_time(rid, true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Growth.speed = "paused"
	PlotField.spread = true
	MoversView.on = true
	for i in 60: await tree.process_frame
	_level("high")
	for i in 30: await tree.process_frame
	Growth.speed = "slow"
	await _run_1x(tree, rid, 20.0, "only 1x: High, the first 20 s after loading")
	await _run_1x(tree, rid, 25.0, "only 1x: High, the next 25 s")
	await _run_1x(tree, rid, 25.0, "only 1x: High, the 25 s after that")
	var log_: Script = load("res://scripts/freeze_log.gd")
	log_.call("ready"); log_.set("on", true); log_.set("fine_on", true); (log_.get("cfg") as Dictionary)["limit_ms"] = 1.0e9
	if log_.get("usual") is Dictionary: (log_.get("usual") as Dictionary).clear(); log_.set("usual_n", 0)
	_level("low")
	for i in 60: await tree.process_frame
	await _run_1x(tree, rid, 30.0, "only 1x: Low (the card hardly counts: what the processor needs)")
	if log_.get("usual") is Dictionary and int(log_.get("usual_n")) > 0:
		var U: Dictionary = log_.get("usual"); var un := U.keys()
		un.sort_custom(func(a, b): return U[a] > U[b])
		print("PC test: only 1x: an ordinary picture, in ms: " + ", ".join(un.slice(0, 16).map(func(k): return "%s %.1f" % [k, U[k] / 1000.0 / int(log_.get("usual_n"))])))
	Growth.speed = "paused"
	print("PC test: only 1x: done")
	await tree.create_timer(1.0).timeout
	OS.kill(OS.get_process_id())

static func _part_of(n: Node) -> String:
	var s := String(n.name)
	if s == "Field": return "field"
	if s == "Sea" or s == "IslandSeaBed": return "the sea"
	if s in ["GroundCover", "HillGrass"]: return "ground plants and grass"
	if s == "IslandTrees": return "the trees"
	if s.begins_with("Cliffs") or s.begins_with("Crags") or s.begins_with("Boulders") or s == "SeaRocks": return "rocks and cliffs"
	if s.begins_with("IslandGround") or s.begins_with("IslandFar") or s == "Ground": return "the ground"
	if s == "PlayerTerraces": return "the terraces"
	if n.has_node("Wall0") or n.has_node("Roof"): return "the houses"
	return "everything else"

static func _all_in(of: Array) -> Array:
	var out := []
	for n in of:
		if not is_instance_valid(n): continue
		if n is GeometryInstance3D: out.append(n)
		out += _all_in(n.get_children())
	return out

## Not drawn, whatever the game says about it meanwhile (it hides and shows a good deal by itself, so it is said again before every picture).
func _part(out: Array, what: String, of: Array) -> void:
	var had := {}
	out.append([what, func():
		for g in of:
			if is_instance_valid(g) and g.visible:
				had[g] = true
				g.visible = false, func():
		for g in had:
			if is_instance_valid(g): g.visible = true
		had.clear(), true])
