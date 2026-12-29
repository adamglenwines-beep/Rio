extends RefCounted
## FIRST1 (29 Dec 2026): which things make the graphics card prepare a drawing program in the middle of play? It writes down every picture in which programs are
## prepared, how many, how long the picture took, and what was new in it. Needs the PC renderer (a small window is enough):
##   godot --path godot --rendering-method forward_plus --rendering-driver vulkan --resolution 320x180 -- --play --plotdraw --askplots --seachart --qasave=late --qa=res://tests/qa/first_seen.gd
##   --every=4                             "play" draws only every fourth picture (a computer without a graphics card)
##   --parts=tools,cards,tour,chart,play   what is done, in this order (all)     --days=2 --speed=fastest   for the part "play"
##   --parts=watch                         only looks on, beside another script (--freshstart --freshlook)
## Without a graphics card (--headless, or --kinds in a window): it looks at every new thing instead and says which are of a kind that is neither there at the opening nor on the list of
## data/first_draw.json: those would hold the picture up (tools/run/first_seen.sh, the check for a release).
## Of the five numbers three hold the picture up: canvas (panels and signs), surface (made as a thing comes into the scene, waited for if it is seen at once), draw (made in the
## middle of the drawing). mesh (as a model file is read) and special (a quicker twin) are made on other threads and hold nothing up.
const QA := preload("res://tests/qa/qa.gd")
const KINDS := [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]
static var kept                                                # (so that it goes on when the scene is built again)
var m; var tree: SceneTree; var root: Window; var f
var doing := "opening"
var nr := 0
var was := []
var known := {}                                                # every kind of thing seen so far
var pre := 0; var last := 0
var usual := 0.0                                               # a usual picture, in ms
var sums := {}                                                 # what was being done -> [pictures, canvas, mesh, surface, draw, special]
var found := []


func run(main) -> void:
	kept = self
	m = main; tree = m.get_tree(); root = tree.root; f = m.field
	Play.cfg["autosave"] = false
	FreezeLog.ready(); FreezeLog.on = true
	if QA.arg("scale") != "":
		root.scaling_3d_scale = float(QA.arg("scale"))
	flat = DisplayServer.get_name() == "headless" or QA.has("kinds")
	if flat:
		_start_flat()
	was = count()
	print("First seen: before the first picture: %s, %d ms since the start" % [was, Time.get_ticks_msec()])
	last = Time.get_ticks_usec()
	RenderingServer.frame_pre_draw.connect(func(): pre = Time.get_ticks_usec())
	if not flat: RenderingServer.frame_post_draw.connect(picture)
	var parts := QA.arg("parts", "tools,cards,tour,chart,play").split(",")
	if "watch" in parts:
		doing = "play"
		if flat: tree.root.tree_exiting.connect(report)
		return
	PlotField.spread = true
	MoversView.on = true
	await pics(12)
	while not f._steps.is_empty():
		await tree.process_frame
	await pics(int(QA.arg("wait", "30")))
	print("First seen: open after %d ms" % Time.get_ticks_msec())
	for p in parts:
		await call(p)
	doing = "end"
	report()
	tree.quit(0)


static func count() -> Array:
	return KINDS.map(func(k): return int(Performance.get_monitor(k)))


func pics(n: int) -> void:
	for i in n:
		await tree.process_frame


## After every picture.
func picture() -> void:
	nr += 1
	var now := Time.get_ticks_usec()
	var ms := (now - last) / 1000.0
	var draw := (now - pre) / 1000.0
	var n := count()
	var d := range(5).map(func(i): return n[i] - was[i])
	was = n
	if d[0] + d[1] + d[2] + d[3] > 0 or nr == 1 or doing != _scanned:
		var fresh := look_round()
		_scanned = doing
		if d[0] + d[1] + d[2] + d[3] > 0:
			var s: Array = sums.get_or_add(doing.get_slice(":", 0), [0, 0, 0, 0, 0, 0])
			s[0] += 1
			for i in 5: s[i + 1] += d[i]
			print("First seen: [%s] picture %d, %.0f s: programs %s | %.0f ms (drawing %.0f, usual %.0f) | %s" % [doing, nr, Coin.clock, d, ms, draw, usual, "; ".join(fresh.slice(0, 40)) if nr > 1 else "%d kinds" % fresh.size()])
	else:
		usual = ms if usual == 0.0 else lerpf(usual, ms, 0.1)
	last = Time.get_ticks_usec()
var _scanned := ""


# ---------------------------------------------------------------- without a graphics card: only the kinds

var flat := false
var _new := []                                                 # [when it came, the thing]
var _looks := 0
var listed := {}
var missing := {}


func _start_flat() -> void:
	FirstDraw.ready()
	for k in FirstDraw.cfg.kinds: listed[k] = true
	tree.node_added.connect(func(x: Node):
		if x is GeometryInstance3D: _new.append([_looks, x]))
	tree.process_frame.connect(_look_flat)


func _look_flat() -> void:
	_looks += 1
	var some := []
	while not _new.is_empty() and _new[0][0] < _looks - 1:
		some.append(_new.pop_front()[1])
	if _looks % 200 == 5:                                      # (and all of them now and then: a material can change)
		var todo: Array = [root]
		while not todo.is_empty():
			var x: Node = todo.pop_back()
			todo.append_array(x.get_children())
			if x is GeometryInstance3D: some.append(x)
	for x in some:
		if not is_instance_valid(x) or not x.is_inside_tree(): continue
		for k in FirstDraw.kinds_of(x):
			if known.has(k): continue
			known[k] = true
			print("First seen: kind %s" % k)
			if _looks > 5 and not listed.has(k):
				missing[k] = true
				print("First seen: NOT ON THE LIST [%s, %.0f s]: %s | %s" % [doing, Coin.clock, k, String(x.get_path()).right(90)])


func report() -> void:
	if flat:
		var gone: Array = FirstDraw.cfg.kinds.filter(func(k): return FirstDraw.sample(k) == null)
		for k in gone: print("First seen: on the list, but no longer in the game: %s" % k)
		print("First seen: %s: %d kinds seen, %d on the list, %d would hold the picture up" % ["PASS" if missing.is_empty() and gone.is_empty() else "FAIL", known.size(), listed.size(), missing.size()])
		return
	print("First seen: in all: pictures, canvas, mesh, surface, draw, special")
	for k in sums:
		print("First seen: sum %-12s %s" % [k, sums[k]])


## Every kind of thing in the scene that was not there at the last look. A kind: what decides the program (shader, switches of the material, form of the mesh).
func look_round() -> Array:
	var out := []
	var todo: Array = [root]
	while not todo.is_empty():
		var x: Node = todo.pop_back()
		todo.append_array(x.get_children())
		var here := []
		if x is GeometryInstance3D:
			here = FirstDraw.kinds_of(x)
		elif x is CanvasItem and x.is_visible_in_tree():
			here = ["2D " + (FirstDraw.sig(x.material) if x.material else "plain")]
		for k in here:
			if not known.has(k):
				known[k] = true
				if not k.begins_with("2D"): print("First seen: kind %s" % k)
				out.append("%s%s <%s>" % [String(m.get_path_to(x)).right(70) if is_instance_valid(m) else x.name, "" if not x is Node3D or x.is_visible_in_tree() else " (hidden)", k])
	return out


# ---------------------------------------------------------------- what is done

func view(at: Vector2, dist: float, yaw := 75.0, pitch := -36.0) -> void:
	m.cam.set_view({"target": Vector3(at.x, maxf(0.0, m.cam.ground_h(at.x, at.y)), at.y), "yaw": yaw, "pitch": pitch, "dist": dist, "fov": 45.0})


## The places it looks at: every town's well from near and far, by turns.
func places() -> Array:
	var o := []
	for d in [[28.0, -20.0], [70.0, -36.0], [180.0, -40.0], [600.0, -40.0]]:
		for t in Towns.ids():
			var w: Vector2 = Towns.book(int(t)).at
			o.append([w, d[0], d[1]])
	return o


func hour(h: float) -> void:
	var day := float(Coin.cfg.rent.every_seconds)
	for i in 400:                                              # (the clock of the day by trying: the rules of the hours are the game's)
		var c := floorf(Coin.clock / day) * day + day * i / 400.0
		var keep: float = Coin.clock
		Coin.clock = c
		if absf(f.day_hour() - h) < 0.12: return
		Coin.clock = keep


func tour() -> void:
	var sp := Growth.speed
	Growth.speed = "paused"
	var clock: float = Coin.clock
	for h in [12.0, 19.0, 23.5, 5.5]:
		hour(h)
		for p in places():
			doing = "tour: %.0f h, %.0f m" % [h, p[1]]
			view(p[0], p[1], 75.0, p[2])
			await pics(3)
	Coin.clock = clock
	Growth.speed = sp


func tools() -> void:
	var gu = f.game_ui
	view(Towns.book(int(Towns.ids()[0])).at, 90.0)
	for t in gu.cfg.tools:
		if not gu.tool_buttons.has(t.id): continue
		doing = "tools: " + str(t.id)
		gu.tool_press(str(t.id))
		await pics(3)
		await wave()
		gu.tool_press(str(t.id))
		await pics(2)
	for id in gu.bar_items:
		doing = "tools: bar " + str(id)
		var b: Control = gu.bar_items[id] if gu.bar_items[id] is Control else gu.bar_items[id].button
		await mouse(b.get_global_rect().get_center())
		await tree.create_timer(0.6).timeout
		await pics(3)
		gu._bar_click(str(id))
		await pics(3)
	for n in ["menu_panel", "help_panel", "saves_panel", "credits", "menu"]:
		if n in gu and gu.get(n) is Control:
			doing = "tools: " + n
			gu.get(n).visible = true
			await pics(2)
			gu.get(n).visible = false
	for g in tree.get_nodes_in_group(&"graphics"):
		if g is GraphicsPage and g is CanvasItem:
			doing = "tools: graphics"
			g.visible = true; await pics(2); g.visible = false


func mouse(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = root.get_final_transform() * at
	e.global_position = e.position
	Input.parse_input_event(e)
	await pics(2)


## The mouse goes over the picture, and at one place it clicks and turns back.
func wave() -> void:
	var s := root.get_visible_rect().size
	for q in [Vector2(0.3, 0.45), Vector2(0.45, 0.5), Vector2(0.6, 0.4), Vector2(0.5, 0.35)]:
		await mouse(s * q)
	if f.tool in ["draw", "zone", "terrace"]:
		for q in [Vector2(0.45, 0.5), Vector2(0.6, 0.42)]:
			for down in [true, false]:
				var e := InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = root.get_final_transform() * (s * q); e.global_position = e.position
				Input.parse_input_event(e)
			await mouse(s * (q + Vector2(0.05, 0.02)))
		for down in [true, false]:
			var k := InputEventKey.new()
			k.keycode = KEY_ESCAPE; k.pressed = down
			Input.parse_input_event(k)
		await pics(2)


## One card of every kind: a house of every use, a placed thing of every kind.
func cards() -> void:
	f.set_tool("select")
	var had := {}
	for h in f.plots.houses:
		var u := str(h.get("use", "home")) + str(h.get("kind", ""))
		if had.has(u): continue
		had[u] = true
		doing = "cards: house " + u
		view(h.m, 60.0)
		f.picked = h.m
		f._fill_picker()
		await pics(4)
		f.close_picker()
		await pics(1)
	for s in f.services:
		var u := str(s.get("key", s.get("kind", s.get("id", "?"))))
		if had.has("s" + u): continue
		had["s" + u] = true
		doing = "cards: placed " + u
		view(s.get("at", s.get("c", Vector2.ZERO)), 60.0)
		if f.is_dock_card(s): f.open_dock_card(s, int(s.get("town", 0)))
		else: f._fill_service_popup(s)
		await pics(4)
		f.close_picker()
		await pics(1)


func chart() -> void:
	doing = "chart"
	for d in [600.0, 1100.0, 1500.0, 600.0]:
		view(Towns.book(int(Towns.ids()[0])).at, d)
		await tree.create_timer(1.5).timeout
		await pics(4)


func play() -> void:
	Growth.speed = QA.arg("speed", "fastest")
	var day0: int = Records.today
	var at0: float = Coin.clock
	var said := -1
	var P := places()
	var i := 0
	var hold := 60 if flat else 8                              # pictures at each place
	var every := int(QA.arg("every", "1"))
	while Records.today - day0 + (Coin.clock - at0) / float(Coin.cfg.rent.every_seconds) < float(QA.arg("days", "2")):
		if int(f.day_hour()) / 3 != said:
			said = int(f.day_hour()) / 3
			print("First seen: ... day %d, %d h, picture %d" % [Records.today - day0, f.day_hour(), nr])
		var p: Array = P[(i / hold) % P.size()]
		if i % hold == 0: view(p[0], p[1], float(i % 360), p[2])
		root.disable_3d = i % every != every - 1                # (without a graphics card a whole picture takes seconds: one of so many is drawn)
		i += 1
		doing = "play: %s, day %d, %.1f h, %.0f m" % [Growth.speed, Records.today - day0, f.day_hour(), p[1]]
		_scanned = doing
		await tree.process_frame
	root.disable_3d = false
