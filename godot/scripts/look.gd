class_name Look
extends RefCounted
## The rest of the Cala look in the real game (roofs and shadows run, 17 Dec 2026): A1 haze, G1 ground, B1 bushes,
## S1 shade. Numbers in data/look.json; each part has its own switch.

static var cfg := {}
static var a1_on := false
static var g1_on := false
static var b1_on := false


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


## G1: the ground's colours on a field material (and anything copied from it).
static func ground(m: ShaderMaterial) -> void:
	if m == null or not cfg.has("g1"):
		return
	var g: Dictionary = cfg.g1 if g1_on else cfg.g1.old
	for k in ["grass", "dry", "earth", "scrub", "soil", "green", "rock_a", "rock_b", "sand", "packed"]:
		var c: Array = g[k]
		m.set_shader_parameter("g_" + k, Vector3(c[0], c[1], c[2]))
	m.set_shader_parameter("g_patch", float(g.patch))
