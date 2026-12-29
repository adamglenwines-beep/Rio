extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## V12 (25 Dec 2026): the repairs of the sea, from the places the plan names, by day, in the evening and at night.
## --out=<dir>  --only=a,b (views)  --takes="name:number=value,number=value|name2:..." : the same view again with other numbers in the sea's shader
## (new and old = the switch "Sea: repairs" on and off; without --takes one picture as the game starts). --view=name,x,z,yaw,pitch,dist[,hour] : one more view.
## --row=N : N pictures one after another, the sea moving (start Godot with --fixed-fps 12).
## --time=N : no pictures; the old sea, the new one and no sea at all take turns N times at each place, and the middle time of a frame is printed for each.
## The sea's clock is set to the same moment for every picture, so old and new show the same waves. --samples=4 : the corner shade as his card draws it.

const VIEWS := [
	["cala66", 76, 72, 112, -52, 66, 12.0], ["cala100", 78, 78, 100, -48, 100, 12.0], ["cala150", 78, 78, 100, -48, 150, 12.0],
	["cala66am", 76, 72, 112, -52, 66, 8.0], ["cala66pm", 76, 72, 112, -52, 66, 17.0], ["calatarget", 84, 80, 118, -40, 50, 12.0], ["calaeast", 98, 60, 60, -45, 45, 12.0], ["calalow8", 84, 72, 160, -12, 40, 8.0], ["calalow12", 84, 72, 160, -12, 40, 12.0],
	["porto100", 92, -74, 180, -48, 100, 12.0], ["porto40", 92, -74, 150, -40, 40, 12.0],
	["gian150", 459, 79, 300, -52, 150, 12.0], ["gianbay", 528, 122, 48, -45, 120, 12.0], ["palm150", 424, -185, 270, -52, 150, 12.0], ["palmbay", 480, -300, 172, -45, 120, 12.0],
	["gorg120", 18, -529, 45, -45, 130, 12.0],
	["open", 170, 60, 250, -35, 90, 12.0],
	["shade", 88, -80, 150, -42, 55, 15.5],
	["portolow", 92, -74, 150, -10, 45, 17.5], ["calalow", 84, 72, 160, -12, 40, 17.5], ["calaeve", 78, 78, 100, -48, 100, 17.5],
	["portonight", 92, -74, 180, -35, 70, 21.5], ["calanight", 78, 78, 100, -48, 100, 21.5],
]


func run(m) -> void:
	var out := QA.arg("out", "/tmp/sea_repairs")
	var views := VIEWS.duplicate()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--view="):
			var b: PackedStringArray = a.trim_prefix("--view=").split(",")
			views.append([b[0], float(b[1]), float(b[2]), float(b[3]), float(b[4]), float(b[5]), float(b[6]) if b.size() > 6 else 12.0])
	if QA.arg("only") != "":
		views = views.filter(func(v): return v[0] in QA.arg("only").split(","))
	views.sort_custom(func(a, b): return a[6] < b[6])
	var takes := []
	for tk in QA.arg("takes", "now:").split("|"):
		var set := {}
		for kv in tk.get_slice(":", 1).split(",", false):
			set[kv.get_slice("=", 0)] = kv.get_slice("=", 1)
		takes.append([tk.get_slice(":", 0), set])
	QA.prep(m, 12.0)
	for a in OS.get_cmdline_user_args():                       # V14: --wall=x,z/x,z/... : a breakwall that stands there from the start, to see the calm behind it
		if a.begins_with("--wall="):
			var pts := []
			for q in a.trim_prefix("--wall=").split("/"):
				pts.append(Vector2(float(q.get_slice(",", 0)), float(q.get_slice(",", 1))))
			m.field.services.append({"kind": "breakwall", "at": pts[0], "pts": pts, "town": 0, "y": 0.0, "dir": Vector2(0, 1), "island": m.field.isle_name(pts[0])})
			m.field._draw_breakwall(m.field, m.field.services[-1])
	if QA.has("info") and m.field:
		for s in m.field.services:
			print("SEA %s town %s at %.0f,%.0f" % [s.kind, str(s.get("town", 0)), s.at.x, s.at.y])
	if QA.arg("samples") != "":
		m.get_viewport().msaa_3d = Viewport.MSAA_4X
	m.get_viewport().disable_3d = true
	for i in (60 if QA.arg("wall") != "" else 10):               # (V14: the calm behind a wall is worked out within 20 frames of its being there)
		await m.get_tree().process_frame
	m.get_viewport().disable_3d = false
	Engine.time_scale = 0.0
	var mat: ShaderMaterial = m.valley_water
	for v in views:
		if not is_equal_approx(m.time_h, v[6]):
			m._set_time(v[6])
		QA.look(m, Vector3(v[1], 0.0, v[2]), v[3], v[4], v[5])
		if QA.arg("time") != "":
			await _time(m, v[0], int(QA.arg("time", "3")))
			continue
		for tk in takes:
			_repairs(m, not (str(tk[0]).begins_with("old") and not str(tk[0]).begins_with("oldfloor") and not str(tk[0]).begins_with("oldwaves") and not str(tk[0]).begins_with("oldisles") and not str(tk[0]).begins_with("oldshore") and not str(tk[0]).begins_with("oldfronts")))
			_switch(m, "sea_isles", not (str(tk[0]).begins_with("oldisles") or str(tk[0]).begins_with("oldwaves")))      # V13: "oldisles" = only the floors as in v1.418, "oldwaves" = all of V13 off
			_switch(m, "sea_waves", not str(tk[0]).begins_with("oldwaves"))      # V13: "oldwaves" = v1.418's waves and foam over the new floor
			_switch(m, "sea_shore", not str(tk[0]).begins_with("oldshore"))    # V14: "oldshore" = v1.422's shore
			_switch(m, "sea_fronts", not str(tk[0]).begins_with("oldfronts"))    # N2: "oldfronts" = v1.464's foam at the shore
			_switch(m, "sea_open", not (str(tk[0]).begins_with("oldopen") or str(tk[0]).begins_with("before")))    # Y5: "oldopen" (or "before") = v1.424's open sea
			_switch(m, "sea_depth", not str(tk[0]).begins_with("flat"))      # Y4: a take whose name begins with "flat" has the floor of before Y4
			_switch(m, "sea_beds", not str(tk[0]).begins_with("oldfloor"))      # V12b: a take whose name begins with "oldfloor" has V12's sea over the old floor
			var was := {}
			for p in tk[1]:
				was[p] = mat.get_shader_parameter(p)
				var w := str(tk[1][p]).split("/")
				mat.set_shader_parameter(p, float(w[0]) if w.size() == 1 else (Vector2(float(w[0]), float(w[1])) if w.size() == 2 else (Vector3(float(w[0]), float(w[1]), float(w[2])) if w.size() == 3 else Vector4(float(w[0]), float(w[1]), float(w[2]), float(w[3])))))
			Sea._clock = float(QA.arg("clock", "30"))
			await QA.snap(m, "%s/%s%s.jpg" % [out, v[0], "" if tk[0] == "now" else "-" + tk[0]], 6)
			print("SEA picture %s %s after %d s" % [v[0], tk[0], Time.get_ticks_msec() / 1000])      # (a run that says nothing for five minutes is stopped)
			for n in int(QA.arg("row", "0")):
				Engine.time_scale = 1.0
				await QA.snap(m, "%s/%s-%s-%02d.jpg" % [out, v[0], tk[0], n], 1)
				Engine.time_scale = 0.0
			for p in was:
				mat.set_shader_parameter(p, was[p])
	print("SEA done, %d pictures" % (views.size() * takes.size()))
	if QA.has("hard"):                                          # Y4: --hard = end at once (on GitHub's machines the game often hangs for 15 minutes as it closes)
		await m.get_tree().create_timer(0.5, true, false, true).timeout
		OS.kill(OS.get_process_id())
	m.get_tree().quit()


## One line a place: the time of a frame with each sea, in turns inside one game. "none" (the sea hidden) shows that the clock can tell a difference, and
## what the sea costs at all. The shader that was on is asked for its text, so that a line never claims a sea that was not drawn.
func _time(m, view: String, rounds: int) -> void:
	var t: SceneTree = m.get_tree()
	var got := {"old": [], "new": [], "none": []}
	var less := {}                                             # --less=light,glints,... : the new sea again without one of its parts, to see what that part costs
	for part in QA.arg("less").split(",", false):
		less["no " + part] = _without(part)
		got["no " + part] = []
	for r in rounds:
		for k in got.size():
			var look: String = got.keys()[(k + r) % got.size()]      # (each comes first, second and last equally often)
			_repairs(m, look != "old")
			if less.has(look):
				m.valley_water.shader = less[look]
			m.valley_sea.visible = look != "none"
			Sea._clock = 30.0
			var is_old: bool = m.valley_water.shader.code.contains("#define OLD_SEA")
			if is_old != (look == "old"):
				print("SEA time WRONG: asked for %s, the shader says otherwise" % look)
			for i in 9:
				var t0 := Time.get_ticks_usec()
				await RenderingServer.frame_post_draw
				await t.process_frame
				if i > 2:
					got[look].append((Time.get_ticks_usec() - t0) / 1000.0)
			if less.has(look):
				m.valley_water.shader = SeaMend.shader()
	m.valley_sea.visible = true
	var line := ""
	for look in got:
		got[look].sort()
		line += " %s %.0f (%.0f to %.0f)" % [look, got[look][got[look].size() / 2], got[look][got[look].size() / 4], got[look][got[look].size() * 3 / 4]]
	print("SEA time %s, ms:%s" % [view, line])


## The new sea's shader with one part left out, or several ("light+glints"); "same" = nothing left out: new against the old text (bZ), both handled alike.
func _without(parts: String) -> Shader:
	var code: String = (load(SeaMend.FILE) as Shader).code
	for part in parts.split("+"):
		var was := code
		match part:
			"light":
				code = code.left(code.rfind("void light()")) + "#endif\n"
			"glints":                                             # (the places and what they need, all of it)
				var a := code.find("\tglint_two = vec4(0.0, 1.0, 0.0, 1.0);")
				var b := code.find("// V12: the light on the sea.")
				code = code.left(a) + "\tglint_two = vec4(0.0, 1.0, 0.0, 1.0);\n\tglint_lie = vec4(0.0);\n}\n" + code.substr(b)
			"sky":
				code = code.replace(" + sky_clear * (share * (1.0 - foam) * (1.0 - 0.5 * hz));", ";")
			"rock":
				code = code.replace("if (through > 0.0) {", "if (through > 1e9) {")
			"grass":
				code = code.replace("wn1 += (rn - 0.47", "wn1 += 0.0 * (rn - 0.47")
			"mirror":                                             # (as blurred as the old sea has it)
				code = code.replace("mix(mix(mend_rough.x, mend_rough.y, smoothstep(0.25, 0.55, along_it)), 0.7, foam)", "mix(rough, 0.7, foam)")
		if part.begins_with("b"):                                 # b1, b2, ...: the piece of the file from the n-th "OLD_SEA" on read the old way (bA = all of them but the first, the settings; bZ = all: then it is the old sea word for word)
			var bits := code.split("OLD_SEA")
			code = bits[0]
			for i in range(1, bits.size()):
				var old_way := part == "bA" and i > 2 or part == "bZ" and i > 1 or part == "b%d" % i
				if old_way and code.ends_with("#ifdef "):
					code = code.trim_suffix("#ifdef ") + "#ifndef NOWHERE" + bits[i]
				elif old_way and code.ends_with("#ifndef "):
					code = code.trim_suffix("#ifndef ") + "#ifdef NOWHERE" + bits[i]
				else:
					code += "OLD_SEA" + bits[i]
		if code == was and part != "same":
			print("SEA time WRONG: nothing was left out for ", part)
	var s := Shader.new()
	s.code = code
	return s


func _repairs(m, yes: bool) -> void:
	_switch(m, "sea_mend", yes)


func _switch(m, what: String, yes: bool) -> void:
	if (StoneRun.cfg.switches as Dictionary).has(what) and StoneRun.on(what) != yes:
		StoneRun.set_on(what, yes)
		m._stone_switched(what)
