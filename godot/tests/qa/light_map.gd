extends RefCounted
## LIGHT2, step 1 (29 Dec 2026): would a map of light in place of the dark corners make High faster? A measuring tool only: no file of the game is changed by it, nothing is kept, the numbers in the map are made up.
## (days -22; called by pc_test.gd)
##   godot --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/light_map.gd [--shot=x.jpg] [--short] [--views=usual,close] [--proof] [--plain]
## What the card does is what the real thing would do (docs/mockups/light-map/README.md): a box of points round the town, 1 m apart and 1.5 m up, six directions each, four 8-bit numbers a direction (how much sky, and the
## sunlight that comes back from round about in three colours). Every dot of the ground, the paving, the walls, the roofs, the rock and the stone walls reads it three times (once for each axis of its direction, half a metre
## off the surface) and what comes out takes the place of the light from all round (IRRADIANCE), so the card cannot leave it out. How we know: the same picture with other numbers in the map is another picture ("PROOF").
## How the shaders get it: a second copy of each, made here from its own words, with the reading as the last thing it does. The game's own shaders stay as they are and are put back; the picture is compared, dot by dot.
const QA := preload("res://tests/qa/qa.gd")
const WHO := {"walls": ["plaster", "plaster_tex", "weathered_plaster", "dressed_stone", "painted_wood", "window_rooms", "stone_wall", "wall_mortar", "rough_stone"],
	"roofs": ["roof_tiles", "roof"],
	"ground": ["field", "paving", "ground", "yard_earth", "wall_foot", "quay_fill", "terrace_steps", "terrace_face", "terrace_wall", "boat_ramp"],
	"rock": ["cliff_solid", "cliff_skin", "cliff_stone", "rock", "wet_rock"]}
const DIRS := 6

const WORDS := "
global uniform sampler3D lm_tex : filter_linear, repeat_disable;
global uniform vec4 lm_from;
global uniform vec4 lm_over;
global uniform vec4 lm_sky;
global uniform vec4 lm_sun;
vec4 lm_read(vec3 lm_at, vec3 lm_n) {
	vec3 lm_u = (lm_at + lm_n * 0.5 - lm_from.xyz) * lm_over.xyz;
	float lm_edge = min(min(min(lm_u.x, 1.0 - lm_u.x), min(lm_u.z, 1.0 - lm_u.z)), 1.0 - lm_u.y);
	float lm_h = clamp(lm_u.y * lm_from.w, 0.5, lm_from.w - 0.5);
	vec3 lm_way = lm_n * lm_n;
	vec3 lm_neg = step(lm_n, vec3(0.0));
	vec4 lm_v = textureLod(lm_tex, vec3(lm_u.xz, (lm_h + lm_neg.x * lm_from.w) * lm_over.w), 0.0) * lm_way.x;
	lm_v += textureLod(lm_tex, vec3(lm_u.xz, (lm_h + (2.0 + lm_neg.y) * lm_from.w) * lm_over.w), 0.0) * lm_way.y;
	lm_v += textureLod(lm_tex, vec3(lm_u.xz, (lm_h + (4.0 + lm_neg.z) * lm_from.w) * lm_over.w), 0.0) * lm_way.z;
	return vec4(lm_v.a * lm_sky.rgb + lm_v.rgb * lm_sun.rgb, clamp(lm_edge * 20.0, 0.0, 1.0));
}
"
const READ := "
	IRRADIANCE = lm_read((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz));
"

## The ways in turns: [letter, words, the map is read, dark corners, the two lights without shadows that the map would take the place of]
const WAYS := {
	"A": ["High as it is", false, true, true],
	"B": ["the map, no dark corners", true, false, true],
	"C": ["no map, no dark corners", false, false, true],
	"D": ["the map and dark corners", true, true, true],
	"E": ["as B, fill and bounce lights off too", true, false, false],
}

var main
var tree: SceneTree
var rid: RID
var short := false
var no_corners := false
var on := false
var mats := {}                             # material -> its own shader
var copy := {}                             # shader -> its copy with the reading
var others := {}                           # what is lit and does not read the map: word -> how many materials
var maps := []                             # the map, and the same with other numbers
var began := 0
var sky_light := Vector4.ZERO
var faults := 0                             # what was not as expected: then the result does not count


func run(m) -> void:
	main = m
	tree = m.get_tree()
	began = Time.get_ticks_msec()
	short = QA.has("short")                                  # (a machine without a graphics card: only that it runs)
	if not short:                                            # (should anything get stuck: his PC is not kept busy for the 45 minutes that run.ps1 would wait)
		tree.create_timer(QA.arg("most", "720").to_float(), true, false, true).timeout.connect(func():
			print("PC test: light: STOPPED: it took too long; what is printed so far may still be read")
			tree.quit())
	var vp: Viewport = m.get_viewport()
	rid = vp.get_viewport_rid()
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	PlotField.spread = true
	MoversView.on = true
	vp.disable_3d = short
	for i in 60: await tree.process_frame
	while not m.field._steps.is_empty(): await tree.process_frame
	var Q: Object = load("res://scripts/quality.gd")
	Q.call("ready")
	Q.call("set_level", "high", false)                        # (false: never kept)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(rid, true)
	if m.field.game_ui: m.field.game_ui.hidden = true
	for u in m.get_children() + m.field.get_children():       # (the clock on the panels would spoil the comparing)
		if (u is CanvasLayer or u is CanvasItem) and u.visible: u.visible = false
	RenderingServer.frame_pre_draw.connect(_say_again)
	print("PC test: light: %s, %s, Godot %s, window %s, High drawn at %.2f, smoothing %d, dark corners %s" % [RenderingServer.get_video_adapter_name(), OS.get_processor_name(), Engine.get_version_info().string,
		str(tree.root.size), vp.scaling_3d_scale, [0, 2, 4, 8][vp.msaa_3d], "on" if Q.call("corners") else "OFF: NOT AS EXPECTED"])
	var big: int = Towns.ids()[0]
	for t in Towns.ids():
		if Play.families(int(t)) > Play.families(big): big = int(t)
	var well: Vector2 = Towns.book(big).at
	_make_map(well)
	var spot := Vector3(well.x, maxf(0.0, m.cam.ground_h(well.x, well.y)), well.y)
	var shot := QA.arg("shot")
	var tables := []
	var rounds := int(QA.arg("rounds", "1" if short else "4"))
	for v in QA.arg("views", "usual,close").split(","):
		var dist: float = {"usual": 60.0, "close": 22.0, "high": 120.0}[v]
		m.cam.set_view({"target": spot, "yaw": 75.0 if v != "close" else _clear_side(spot, dist), "pitch": -36.0, "dist": dist, "fov": 45.0})
		Coin.clock = float(Coin.cfg.rent.every_seconds) * 0.42     # about ten in the morning
		vp.disable_3d = short
		Engine.time_scale = 1.0
		Growth.speed = "slow"
		await _measure(0.0 if short else 4.0, 60)                # (people come out, near roofs and grass are laid)
		Growth.speed = "paused"
		for i in 40: await tree.process_frame
		Engine.time_scale = 0.0
		RoofTiles.pump(-1.0)
		for i in 90: await tree.process_frame
		vp.disable_3d = false
		_find()
		await _warm(["A", "B", "C", "D", "E"], v)
		await _proof(v, shot)
		tables += await _turns(v, "a pause", ["A", "B", "C", "D", "E"], rounds, 0.0 if short else 1.5)
		Engine.time_scale = 1.0
		Growth.speed = "slow"
		tables += await _turns(v, "played at 1x", ["A", "B", "C"], rounds, 0.0 if short else 3.0)
		Growth.speed = "paused"
	print("PC test: light: lit or not, these do not read the map (kinds of material): %s" % str(others))      # (stalls, service buildings, boats, people, plants, the sea)
	for l in tables: print(l)
	if tables.is_empty(): _fault("nothing was measured")
	print("PC test: light: %s" % ("everything was as expected: the numbers count" if faults == 0 else "%d THINGS WERE NOT AS EXPECTED (see above): THE NUMBERS DO NOT COUNT" % faults))
	print("PC test: light: done after %d s" % ((Time.get_ticks_msec() - began) / 1000))
	Engine.time_scale = 1.0
	tree.quit()


# ---------------------------------------------------------------- the map

## The box: all houses of the biggest town and 12 m round them, at least the README's 108 x 106 x 33 m. The numbers are soft made-up clouds, of about the size the real ones have; the second map has them the other way round.
func _make_map(well: Vector2) -> void:
	var a := well
	var b := well
	var low := 1.0e6
	var high := -1.0e6
	var n := 0
	for h in main.field.plots.houses:
		var at: Vector2 = _at(h)
		if at.distance_to(well) > 150.0: continue               # (another town has a box of its own)
		n += 1
		a = a.min(at); b = b.max(at)
		var y: float = main.cam.ground_h(at.x, at.y)
		low = minf(low, y); high = maxf(high, y + 14.0)
	var size := Vector2(maxf(108.0, b.x - a.x + 24.0), maxf(106.0, b.y - a.y + 24.0)).ceil()
	var from := (a + b) * 0.5 - size * 0.5
	low = minf(low, 0.0) - 1.5
	var layers := maxi(22, ceili((high - low) / 1.5))
	var t0 := Time.get_ticks_msec()
	var rng := RandomNumberGenerator.new()
	rng.seed = 22
	var w := int(size.x)
	var d := int(size.y)
	var one: Array[Image] = []
	var two: Array[Image] = []
	for l in layers * DIRS:
		var small := PackedByteArray()
		small.resize(18 * 18 * 4)
		for i in 18 * 18:
			small[i * 4] = rng.randi_range(20, 110); small[i * 4 + 1] = rng.randi_range(20, 90); small[i * 4 + 2] = rng.randi_range(15, 70)
			small[i * 4 + 3] = rng.randi_range(60, 240)
		for k in 2:
			if k == 1:
				for i in small.size(): small[i] = 255 - small[i]
			var im := Image.create_from_data(18, 18, false, Image.FORMAT_RGBA8, small)
			im.resize(w, d, Image.INTERPOLATE_BILINEAR)
			(one if k == 0 else two).append(im)
	for L in [one, two]:
		var t := ImageTexture3D.new()
		var err := t.create(Image.FORMAT_RGBA8, w, d, layers * DIRS, false, L)
		if err != OK: _fault("the map was not made, error %d" % err)
		maps.append(t)
	var sun: Color = main.sun.light_color.srgb_to_linear() * main.sun.light_energy * 0.35
	var all: Color = main.env.ambient_light_color.srgb_to_linear() * main.env.ambient_light_energy * 1.6
	sky_light = Vector4(all.r, all.g, all.b, 0.0)
	for g in [[&"lm_tex", RenderingServer.GLOBAL_VAR_TYPE_SAMPLER3D, maps[0]], [&"lm_from", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4(from.x, low, from.y, layers)],
			[&"lm_over", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4(1.0 / w, 1.0 / (layers * 1.5), 1.0 / d, 1.0 / (layers * DIRS))],
			[&"lm_sky", RenderingServer.GLOBAL_VAR_TYPE_VEC4, sky_light], [&"lm_sun", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4(sun.r, sun.g, sun.b, 0.0)]]:
		RenderingServer.global_shader_parameter_add(g[0], g[1], g[2])
	print("PC test: light: the map: %d houses, %d x %d x %.0f m, %d points, %.1f MB on the card (made in %d ms)" % [n, w, d, layers * 1.5, w * d * layers, w * d * layers * DIRS * 4 / 1048576.0, Time.get_ticks_msec() - t0])


# ---------------------------------------------------------------- the materials

## Every material that is drawn now: the main surfaces get their copy, the rest is counted.
func _find() -> void:
	var todo := [main]
	var new := 0
	others.clear()
	var seen := {}
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		todo.append_array(n.get_children(true))
		if not n is GeometryInstance3D or not n.is_visible_in_tree(): continue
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
		for x in ms:
			if x == null or seen.has(x): continue
			seen[x] = true
			if mats.has(x): continue
			var w := _word(x)
			if WHO.values().any(func(L): return w in L):
				var own: Shader = x.shader
				if not copy.has(own): copy[own] = _copy(own, w)
				mats[x] = own
				new += 1
				if on and copy[own] != null: x.shader = copy[own]
			else: others[w] = others.get(w, 0) + 1
	if new > 0 and not on:
		var by := {}
		for x in mats: by[_word(x)] = by.get(_word(x), 0) + 1
		print("PC test: light: %d materials in %d shaders read the map: %s" % [mats.size(), copy.size(), str(by)])


func _fault(what: String) -> void:
	faults += 1
	print("PC test: light: NOT AS EXPECTED: " + what)


static func _word(x: Material) -> String:
	return x.shader.resource_path.get_file().get_basename() if x is ShaderMaterial and x.shader != null else x.get_class()


## The shader's own words, with the reading as the last thing its fragment() does. (Its includes are put in first, so that the brackets can be counted.)
func _copy(own: Shader, w: String) -> Shader:
	var code := _whole(own.code, {})
	var at := code.find("void fragment()")
	if at < 0:
		_fault("%s has no fragment()" % w)
		return null
	var i := code.find("{", at) + 1
	var deep := 1
	while i < code.length() and deep > 0:
		var ch := code[i]
		deep += 1 if ch == "{" else -1 if ch == "}" else 0
		i += 1
	if code.substr(at, i - at).contains("return"): _fault("%s leaves its fragment() early" % w)
	var s := Shader.new()
	s.code = (code if QA.has("plain") else code.left(at) + WORDS + code.substr(at, i - 1 - at) + READ + code.substr(i - 1)).replace("\r", "")      # (--plain: the copy without the reading: must give the same dots)
	if s.get_shader_uniform_list().is_empty() != own.get_shader_uniform_list().is_empty(): _fault("the copy of %s was not understood" % w)
	return s


## A shader's words with what it includes put in, without the notes and the parts its #ifdef leave out (as in surfaces.gd). seen: the files put in so far, and "#NAME" for each #define.
static func _whole(code: String, seen: Dictionary) -> String:
	var out := PackedStringArray()
	var ifs := []
	for l in code.replace("\r", "").split("\n"):
		var at := l.find("//")
		if at >= 0 and not l.strip_edges().begins_with("#include"): l = l.left(at)
		var s := l.strip_edges()
		var use: bool = ifs.all(func(x): return x[0])
		if s.begins_with("#ifdef") or s.begins_with("#ifndef"):
			var yes: bool = seen.has("#" + s.get_slice(" ", 1).strip_edges()) == s.begins_with("#ifdef")
			ifs.append([yes, yes])
		elif s.begins_with("#elif"):
			var yes: bool = not ifs[-1][1] and seen.has("#" + s.get_slice("(", 1).get_slice(")", 0)) != s.contains("!")
			ifs[-1] = [yes, ifs[-1][1] or yes]
		elif s.begins_with("#else"): ifs[-1] = [not ifs[-1][1], true]
		elif s.begins_with("#endif"): ifs.pop_back()
		elif not use: continue
		elif s.begins_with("#include"):
			var p := s.get_slice("\"", 1)
			if not seen.has(p):
				seen[p] = true
				out.append(_whole((load(p) as ShaderInclude).code, seen))
		else:
			if s.begins_with("#define"): seen["#" + s.get_slice(" ", 1).get_slice("(", 0)] = true
			out.append(l)
	return "\n".join(out)


func _go(way: String) -> void:
	var w: Array = WAYS[way]
	if on != w[1]:
		on = w[1]
		for x in mats:
			if copy[mats[x]] != null: x.shader = copy[mats[x]] if on else mats[x]
	no_corners = not w[2]
	main.fill.visible = w[3]
	main.bounce.visible = w[3]


## The game sets the dark corners anew at every picture: said again just before it is drawn.
func _say_again() -> void:
	if no_corners: main.env.ssao_enabled = false


# ---------------------------------------------------------------- measuring

## Each way once beforehand, until the card's own programs for it are ready (30 seconds at most).
func _warm(ways: Array, v: String) -> void:
	var t0 := Time.get_ticks_msec()
	for r in 1 if short else 2:
		for w in ways:
			_go(w)
			var was := -1
			var calm := 0
			var t := Time.get_ticks_msec()
			while calm < (1 if short else 25) and Time.get_ticks_msec() - t < 30000:
				await tree.process_frame
				var n := 0
				for k in [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]:
					n += int(Performance.get_monitor(k))
				calm = calm + 1 if n == was else 0
				was = n
			if calm < (1 if short else 25): print("PC test: light: %s: the programs for %s were still being made after 30 s" % [v, w])
	_go("A")
	print("PC test: light: %s: every way's programs made ready in %.0f s" % [v, (Time.get_ticks_msec() - t0) / 1000.0])


## Is it really read? The same picture with other numbers in the map; without the map; and everything back.
func _proof(v: String, shot: String) -> void:
	var a := await _photo("A")
	var b := await _photo("B")
	RenderingServer.global_shader_parameter_set(&"lm_tex", maps[1])
	var b2 := await _photo("B")
	RenderingServer.global_shader_parameter_set(&"lm_tex", maps[0])
	var b3 := await _photo("B")
	RenderingServer.global_shader_parameter_set(&"lm_sky", Vector4(6, 0, 6, 0))      # (a strong pink sky: whatever turns pink reads the map)
	var pink := await _photo("B")
	RenderingServer.global_shader_parameter_set(&"lm_sky", sky_light)
	var c := await _photo("C")
	var d := await _photo("D")
	var a2 := await _photo("A")
	var reads := _other(b, pink, 30)                          # (more than the glow of the pink can do to its neighbours)
	if reads < 10.0 or _other(b, b2) < 5.0: _fault("the map is hardly read")
	print("PC test: light: PROOF %s | a pink sky in the map: %.0f %% of the picture turns pink, so it reads the map | other numbers in the map: %.0f %% changes | the map put back: %.2f %% | map against no map (no corners): %.0f %% | dark corners alone, with the map: %.0f %%, without: %.0f %% | as it was, again: %.2f %%" % [
		v, reads, _other(b, b2), _other(b, b3), _other(b, c), _other(b, d), _other(a, c), _other(a, a2)])
	if shot != "":
		a.save_jpg(shot.replace(".jpg", "-%s-A.jpg" % v), 0.88)
		b.save_jpg(shot.replace(".jpg", "-%s-B.jpg" % v), 0.88)
		pink.save_jpg(shot.replace(".jpg", "-%s-pink.jpg" % v), 0.88)
		if QA.has("proof"):
			c.save_jpg(shot.replace(".jpg", "-%s-C.jpg" % v), 0.88)
			a2.save_png(shot.replace(".jpg", "-%s-A2.png" % v))
			a.save_png(shot.replace(".jpg", "-%s-A.png" % v))


func _photo(way: String) -> Image:
	_go(way)
	for i in 3: await tree.process_frame
	await RenderingServer.frame_post_draw
	var im: Image = main.get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	return im


## How many dots in a hundred differ by more than `least` of 255 (every seventh is asked).
static func _other(a: Image, b: Image, least := 2) -> float:
	var x := a.get_data()
	var y := b.get_data()
	var n := 0
	var all := 0
	for i in range(0, x.size() - 2, 21):
		all += 1
		if absi(x[i] - y[i]) > least or absi(x[i + 1] - y[i + 1]) > least or absi(x[i + 2] - y[i + 2]) > least: n += 1
	return 100.0 * n / maxi(1, all)


## The ways in turns, there and back again: A B C D E A, then E D C B A E ... Each round compares with that round's own A, so that a drift does not count. "Noise" = how much A differs from A.
func _turns(v: String, how: String, ways: Array, rounds: int, secs: float) -> Array:
	var card := {}
	var pic := {}
	var gain := {}
	for w in ways: card[w] = []; pic[w] = []; gain[w] = []
	var noise := 0.0
	var done := 0
	for r in rounds:
		if not short and Time.get_ticks_msec() - began > 480000:     # (a town takes about 7 minutes, loading and all; it takes longer only while the card's programs are made for the first time)
			print("PC test: light: %s, %s: round %d left out: no time left" % [v, how, r + 1]); break
		var order: Array = ways.slice(1)
		if r % 2 == 1: order.reverse()
		var got := {}
		var twice := []
		for w in ["A"] + order + ["A"]:
			_find()                                              # (what the game has made meanwhile)
			_go(w)
			var g := await _measure(secs, 1 if short else 12)
			if w == "A": twice.append(g)
			else: got[w] = g
		got["A"] = [(twice[0][0] + twice[1][0]) * 0.5, (twice[0][1] + twice[1][1]) * 0.5]
		noise = maxf(noise, absf(twice[0][1] - twice[1][1]))
		for w in ways:
			card[w].append(got[w][1]); pic[w].append(got[w][0]); gain[w].append(got[w][1] - got["A"][1])
		done += 1
		print("PC test: light: %s, %s, round %d | the card, ms: A %.1f (first %.1f, last %.1f) | %s | the whole picture, ms: %s" % [v, how, r + 1, got["A"][1], twice[0][1], twice[1][1],
			", ".join(ways.slice(1).map(func(w): return "%s %.1f" % [w, got[w][1]])), ", ".join(ways.map(func(w): return "%s %.1f" % [w, got[w][0]]))])
	_go("A")
	var out := []
	if done == 0: return out
	for w in ways:
		var g: Array = gain[w]
		out.append("PC test: light: TABLE %-6s %-12s | %s %-36s | the card %5.1f ms%s | the whole picture %5.1f ms" % [v, how, w, WAYS[w][0], _mid(card[w]),
			"" if w == "A" else " (%+.1f against A; the rounds: %+.1f to %+.1f)" % [_mid(g), g.min(), g.max()], _mid(pic[w])])
	var own := []
	for r in done: own.append(card["B"][r] - card["C"][r])
	var b: float = _mid(gain["B"])
	out.append("PC test: light: TABLE %-6s %-12s | the map's own cost (B less C): %+.1f ms (the rounds: %+.1f to %+.1f) | A against A differs by up to %.1f | IN SHORT: with the map and without dark corners High is %s" % [v, how, _mid(own), own.min(), own.max(), noise,
		"%.1f ms FASTER" % -b if gain["B"].max() < -noise else "%.1f ms SLOWER" % b if gain["B"].min() > noise else "NOT CLEARLY FASTER (%+.1f)" % b])
	return out


static func _mid(L: Array) -> float:
	var s := L.duplicate()
	s.sort()
	return (s[(s.size() - 1) / 2] + s[s.size() / 2]) * 0.5


## The usual (middle) picture: [the whole picture, the card], in ms. The first quarter of a second after a change does not count (the card tells its time a picture or two later).
func _measure(secs: float, least: int) -> Array:
	for i in (3 if short else 5): await tree.process_frame
	var t0 := Time.get_ticks_usec()
	while not short and Time.get_ticks_usec() - t0 < (250000 if Growth.speed == "paused" else 700000): await tree.process_frame
	var all := []
	var gpu := []
	t0 = Time.get_ticks_usec()
	var t := t0
	while all.size() < least or Time.get_ticks_usec() - t0 < secs * 1.0e6:
		await tree.process_frame
		var t2 := Time.get_ticks_usec()
		all.append((t2 - t) / 1000.0)
		t = t2
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
	return [_mid(all), _mid(gpu)]


static func _at(h: Dictionary) -> Vector2:
	return h.m if h.has("m") else ((h.a as Vector2) + h.b) * 0.5


## Close by a roof between the eye and the well would fill half the picture: of eight sides, the one with the most room (as in surfaces.gd).
func _clear_side(spot: Vector3, dist: float) -> float:
	var at := []
	for h in main.field.plots.houses: at.append(_at(h))
	var best := 75.0
	var most := -1.0
	for k in 8:
		main.cam.set_view({"target": spot, "yaw": 75.0 + 45.0 * k, "pitch": -36.0, "dist": dist, "fov": 45.0})
		var eye := Vector2(main.cam.global_position.x, main.cam.global_position.z)
		var room := 1.0e6
		for h in at: room = minf(room, h.distance_to(Geometry2D.get_closest_point_to_segment(h, eye, Vector2(spot.x, spot.z))))
		if room > most + 0.01: most = room; best = 75.0 + 45.0 * k
	return best
