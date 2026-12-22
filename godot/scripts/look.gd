class_name Look
extends RefCounted
## The rest of the Cala look in the real game (roofs and shadows run, 17 Dec 2026): A1 haze, G1 ground, B1 bushes,
## S1 shade. Numbers in data/look.json; each part has its own switch.

static var cfg := {}
static var a1_on := false
static var g1_on := false
static var b1_on := false
static var shade := 0
static var w1_on := false
static var w2_on := false
static var edges_on := false


static func ready() -> void:
	if not cfg.is_empty():
		return
	var f := FileAccess.open("res://data/look.json", FileAccess.READ)
	if f:
		cfg = JSON.parse_string(f.get_as_text())
	if cfg == null:
		cfg = {}
	var ua := OS.get_cmdline_user_args()
	a1_on = bool(cfg.get("a1", {}).get("on", false))
	if "--nohaze" in ua:
		a1_on = true
	if "--haze" in ua:
		a1_on = false
	g1_on = bool(cfg.get("g1", {}).get("on", false))
	if "--newground" in ua:
		g1_on = true
	if "--oldground" in ua:
		g1_on = false
	b1_on = bool(cfg.get("b1", {}).get("on", false))
	if "--bushes" in ua:
		b1_on = true
	if "--nobushes" in ua:
		b1_on = false
	shade = int(cfg.get("s1", {}).get("step", 0))
	edges_on = bool(cfg.get("s1", {}).get("edges", {}).get("on", false))
	for a in ua:
		if a.begins_with("--shade="):
			shade = int(a.trim_prefix("--shade="))
	if "--edges" in ua:
		edges_on = true
	if "--noedges" in ua:
		edges_on = false
	w1_on = bool(cfg.get("w1", {}).get("on", false))
	w2_on = bool(cfg.get("w2", {}).get("on", false))
	if "--stonebumps" in ua:
		w1_on = true
	if "--nostonebumps" in ua:
		w1_on = false
	if "--stonemix" in ua:
		w2_on = true
	if "--nostonemix" in ua:
		w2_on = false


## G1: the ground's colours on a field material (and anything copied from it).
static func ground(m: ShaderMaterial, day := 1.0) -> void:
	ready()
	if m == null or not cfg.has("g1"):
		return
	var g: Dictionary = cfg.g1
	var o: Dictionary = cfg.g1.old
	var t := lerpf(1.0 - float(g.get("dusk_keep", 0.0)), 1.0, day) if g1_on else 0.0
	for k in ["grass", "dry", "earth", "scrub", "soil", "green", "rock_a", "rock_b", "sand", "packed"]:
		var c: Array = g[k]
		var c0: Array = o[k]
		m.set_shader_parameter("g_" + k, Vector3(lerpf(c0[0], c[0], t), lerpf(c0[1], c[1], t), lerpf(c0[2], c[2], t)))
	m.set_shader_parameter("g_patch", lerpf(float(o.patch), float(g.patch), t))


## S1: the shade step in use (a dictionary of multipliers).
static func shade_step() -> Dictionary:
	var st: Array = cfg.get("s1", {}).get("steps", [])
	if st.is_empty():
		return {"name": "as now", "ambient": 1.0, "fill": 1.0, "sun": 1.0, "blur": 1.4}
	return st[clampi(shade, 0, st.size() - 1)]


## H1 (stone and quay run): the bare stone walls of Level 1 houses. Numbers in data/level1_look.json.
static var level1 := {}


static func level1_ready() -> void:
	if level1.is_empty():
		level1 = JSON.parse_string(FileAccess.get_file_as_string("res://data/level1_look.json"))


## The colour laid over the wall: an island's own from the data, else its stone's, as before.
static func level1_tint(origin: String, before: Color) -> Color:
	level1_ready()
	var c = level1.colour.get(origin)
	return Color(c[0], c[1], c[2]) if c is Array else before


## Make a house's wall material the built stone wall this house has: the same one every time (its seed).
static func level1_wall(wm: ShaderMaterial, spec: Dictionary) -> void:
	level1_ready()
	var L := level1
	var r := float(absi(hash([int(spec.get("seed", 0)), "wall"])) % 10007) / 10007.0
	var pick := float(absi(hash([int(spec.get("seed", 0)), "which"])) % 10007) / 10007.0
	var w: Dictionary = L.walls[-1]
	for one in L.walls:
		if pick < float(one.share):
			w = one
			break
		pick -= float(one.share)
	wm.set_shader_parameter("built", 1.0)
	wm.set_shader_parameter("built_r", r)
	wm.set_shader_parameter("built_m", 1.0 / float(w.metres))
	wm.set_shader_parameter("brick_tex", load("res://textures/" + str(w.colour)))
	wm.set_shader_parameter("stone_nrm", load("res://textures/" + str(w.bumps)))
	wm.set_shader_parameter("built_a", Vector4(float(L.stone_varies), float(L.warm_varies), float(L.bumps), float(L.old_plaster)))
	wm.set_shader_parameter("built_b", Vector4(float(L.foot_h), float(L.foot_scale), float(L.damp), float(L.streaks)))
	wm.set_shader_parameter("built_plaster", Color(L.plaster_col[0], L.plaster_col[1], L.plaster_col[2]))
	var t: Color = spec.bare_tint
	var k := 1.0 + (fposmod(r * 7.0, 1.0) * 2.0 - 1.0) * float(L.house_varies)
	wm.set_shader_parameter("bare_tint", Color(t.r * k, t.g * k, t.b * k))


## The bare walls going up on a building site: the wall the finished house will have, in the same places.
static func level1_site(node: Node, origin: String, seed: int, base_y: float, top_y: float) -> void:
	var wm := ShaderMaterial.new()
	wm.shader = load("res://shaders/plaster.gdshader")
	wm.set_shader_parameter("base_y", base_y)
	wm.set_shader_parameter("top_y", top_y + 50.0)              # no roof over it yet, so no shade under one
	wm.set_shader_parameter("detail_tex", load("res://textures/plaster_detail.jpg"))
	wm.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	wm.set_shader_parameter("bare", 1.0)
	level1_wall(wm, {"seed": seed, "bare_tint": level1_tint(origin, Origins.tint(origin, 1.0) * float(Lime.cfg.bare_shade))})
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			if src != null and src.resource_name in ["BldRubble", "BldFieldstone"]:
				mi.set_surface_override_material(i, wm)
