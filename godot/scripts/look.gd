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
