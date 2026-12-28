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
	if int(QA.arg("days", "5")) == 0:                         # (28 Dec 2026: "days": 0 in a request = one part of the picture off at a time)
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
	if QA.has("draw"):
		await _plants(tree, m)
	tree.quit()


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
	var views := {"usual": 60.0, "close": 22.0, "high": 120.0}
	var secs := float(QA.arg("secs", "2.5"))
	for vn in QA.arg("views", "usual,close,high").split(","):
		var tx: float = at.target[0]; var tz: float = at.target[2]
		c.set_view({"target": Vector3(tx, maxf(0.0, c.ground_h(tx, tz)), tz), "yaw": rad_to_deg(at.yaw), "pitch": -36.0, "dist": views[vn], "fov": 45.0})
		Coin.clock = float(Coin.cfg.rent.every_seconds) * 0.42     # about ten in the morning, for every view: the sun and its shadows stay where they are
		Growth.speed = "slow"
		var run1 := await _measure(tree, rid, 6.0)
		print("PC test: parts: %s view, at 1x: a picture %.1f ms, the card %.1f ms, the processor's drawing %.1f ms; %d things drawn, %d calls, %dk triangles" % ([vn] + run1))
		Growth.speed = "paused"                                    # (the switches in a pause: the same picture every time, and the hour stays)
		if draw: vp.get_texture().get_image().save_jpg(QA.arg("shot", "user://shot.jpg").replace(".jpg", "-%s.jpg" % vn), 0.88)
		var got := {}
		var base := await _measure(tree, rid, secs)
		for r in int(QA.arg("rounds", "2")) if vn == "usual" else 1:
			for s in list:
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
			var one := await _measure(tree, rid, 3.0)
			print("PC test: parts: %s view, as it is: a picture %.1f ms, the card %.1f ms, the processor's drawing %.1f ms; %d things drawn, %d calls, %dk triangles" % ([vn] + one))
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
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)) / 1000]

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
	if own:
		Q.call("back", false)                                      # (and it is never kept: his own choice is not touched)
		out.append(["(nothing changed: how far two equal measurings differ)", func(): pass, func(): pass])
		for lv in qc.get("levels", {}):
			if lv != "now": out.append(["LEVEL %s" % lv, func(): Q.call("set_level", lv, false), func(): Q.call("back", false), false, 45])
		for k in qc.order:
			if k in qc.aside: continue
			for ch in qc.settings[k].choices:
				if ch != "now": out.append(["SET %s: %s" % [k, ch], func(): Q.call("set_one", k, ch, false), func(): Q.call("set_one", k, "now", false), false, 45])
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
		out.append(["in plain grey: %s" % k, func(): for g in ge: if is_instance_valid(g): g.material_override = grey, func(): for g in ge: if is_instance_valid(g): g.material_override = null])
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


## AS1 (28 Dec 2026): what the potted plants cost: the game stands still, the camera looks at the place with the most plants on its houses, from three distances, 8 seconds each time,
## with the plants and without them. Works the same for versions from before AS1.
func _plants(tree: SceneTree, m) -> void:
	if not QA.has("draw"):
		return
	var all := []
	for p in tree.get_nodes_in_group("house_plants"):
		if p is Node3D and (p as Node3D).is_visible_in_tree():
			all.append([(p as Node3D).global_position, (p as Node3D).global_transform.basis.z])
	var best := [0.0, Vector3.ZERO, Vector3.BACK]
	for i in range(0, all.size(), maxi(1, all.size() / 400)):
		var sum := 0.0
		for b in all:
			var d := (all[i][0] as Vector3).distance_to(b[0])
			if d < 14.0 and (all[i][1] as Vector3).dot(b[1]) > 0.7:
				sum += 1.0 - d / 14.0
		if sum > best[0]:
			best = [sum, all[i][0], all[i][1]]
	if best[0] == 0.0:
		print("PC test: plants: none found")
		return
	Growth.speed = "paused"
	QA.prep(m, 11.0)
	var rid: RID = m.get_viewport().get_viewport_rid()
	for v in [["far", 75.0, 42.0, 20.0], ["mid", 26.0, 30.0, 14.0], ["near", 8.0, 14.0, 10.0]]:
		QA.look(m, best[1] + (best[2] as Vector3) * 0.3, rad_to_deg(atan2(best[2].x, best[2].z)) + float(v[3]), -float(v[2]), float(v[1]), 42.0)
		for shown in [true, false, true, false]:
			for p in tree.get_nodes_in_group("house_plants"):
				(p as Node3D).visible = shown
			for i in 90:
				await tree.process_frame
			var ms := []
			var gpu := []
			var t0 := Time.get_ticks_usec()
			var t := t0
			while Time.get_ticks_usec() - t0 < 8000000:
				await tree.process_frame
				var t2 := Time.get_ticks_usec()
				ms.append((t2 - t) / 1000.0)
				t = t2
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
			ms.sort()
			gpu.sort()
			print("PC test: plants, %s, %s: a usual picture %.2f ms, the graphics card's share %.2f ms, %d triangles, %d draw calls" % [v[0], "with them" if shown else "without them", ms[ms.size() / 2], gpu[gpu.size() / 2],
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
