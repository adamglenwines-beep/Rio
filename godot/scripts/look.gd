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
	if "--haze" in ua:
		a1_on = false
	g1_on = bool(cfg.get("g1", {}).get("on", false))
	if "--oldground" in ua:
		g1_on = false
	b1_on = bool(cfg.get("b1", {}).get("on", false))
	if "--nobushes" in ua:
		b1_on = false
	shade = int(cfg.get("s1", {}).get("step", 0))
	edges_on = bool(cfg.get("s1", {}).get("edges", {}).get("on", false))
	for a in ua:
		if a.begins_with("--shade="):
			shade = int(a.trim_prefix("--shade="))
	if "--noedges" in ua:
		edges_on = false
	w1_on = bool(cfg.get("w1", {}).get("on", false))
	w2_on = bool(cfg.get("w2", {}).get("on", false))
	if "--nostonebumps" in ua:
		w1_on = false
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


## S1: the same, for a sun this high (hgt: 0 at 6 am and 6 pm, 1 at noon), with every number filled in. A step with
## "low_sun" eases into the step it names when the sun is low, so mornings, evenings and nights stay as that step has them.
static func shade_at(hgt: float) -> Dictionary:
	var sh := _shade_full(shade_step())
	if not sh.has("low_sun"):
		return sh
	var low := _shade_full(cfg.s1.steps[int(sh.low_sun.step)])
	var t := smoothstep(float(sh.low_sun.from), float(sh.low_sun.to), hgt)
	var out := {}
	for k in ["ambient", "fill", "bounce", "sun", "blur", "colour", "strength", "reach", "power", "in_sun"]:
		out[k] = lerpf(float(low[k]), float(sh[k]), t)
	for k in ["shade_colour", "sun_colour"]:
		out[k] = (low[k] as Color).lerp(sh[k], t)
	return out


static func _shade_full(st: Dictionary) -> Dictionary:
	var c: Dictionary = st.get("corners", {})
	var sc: Array = st.get("shade_colour", [0.66, 0.64, 0.80])
	var su: Array = st.get("sun_colour", [1.0, 1.0, 1.0])
	var out := {"ambient": st.ambient, "fill": st.fill, "bounce": st.get("bounce", st.fill), "sun": st.sun, "blur": st.blur,
		"colour": st.get("colour", 1.22), "strength": c.get("strength", 2.2), "reach": c.get("reach", 1.2), "power": c.get("power", 1.5),
		"in_sun": c.get("in_sun", cfg.get("s1", {}).get("edges", {}).get("light_affect", 0.0)),
		"shade_colour": Color(sc[0], sc[1], sc[2]), "sun_colour": Color(su[0], su[1], su[2])}
	if st.has("low_sun"):
		out["low_sun"] = st.low_sun
	return out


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
	var H := level1_house(int(spec.get("seed", 0)))
	var r: float = H.r
	var w: Dictionary = L.walls[H.which]
	wm.set_shader_parameter("built", 1.0)
	wm.set_shader_parameter("built_r", r)
	wm.set_shader_parameter("built_m", 1.0 / float(w.metres))
	wm.set_shader_parameter("brick_tex", load("res://textures/" + str(w.colour)))
	wm.set_shader_parameter("stone_nrm", load("res://textures/" + str(w.bumps)))
	wm.set_shader_parameter("built_a", Vector4(float(L.stone_varies), float(L.warm_varies), float(L.bumps), float(L.old_plaster)))
	wm.set_shader_parameter("built_b", Vector4(float(L.foot_h), float(L.foot_scale), float(L.damp), float(L.streaks)))
	wm.set_shader_parameter("built_plaster", Color(L.plaster_col[0], L.plaster_col[1], L.plaster_col[2]))
	var t: Color = spec.bare_tint
	wm.set_shader_parameter("bare_tint", Color(t.r * H.k, t.g * H.k, t.b * H.k))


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


## What a house's own seed settles about its walls: which wall it has, its number and how light it is.
static func level1_house(seed: int) -> Dictionary:
	level1_ready()
	var r := float(absi(hash([seed, "wall"])) % 10007) / 10007.0
	var pick := float(absi(hash([seed, "which"])) % 10007) / 10007.0
	var which := (level1.walls as Array).size() - 1
	for i in (level1.walls as Array).size():
		if pick < float(level1.walls[i].share):
			which = i
			break
		pick -= float(level1.walls[i].share)
	return {"r": r, "which": which, "k": 1.0 + (fposmod(r * 7.0, 1.0) * 2.0 - 1.0) * float(level1.house_varies)}


## H2: worked stone: the wall's own colour, `pale` of the way to pale stone. course: the height of one corner stone (0 = plain trim).
static func level1_dressed(tint: Color, pale: float, vary: float, warm: float, grime: float, course := 0.0, r := 0.5) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/dressed_stone.gdshader")
	var L := level1
	var c := Color(float(L.mean[0]) * tint.r, float(L.mean[1]) * tint.g, float(L.mean[2]) * tint.b)
	var P: Array = L.trims.pale_col
	var top := maxf(maxf(tint.r, tint.g), tint.b)                # (the pale stone leans to the island's own colour too)
	var p := Color(float(P[0]) * tint.r / top, float(P[1]) * tint.g / top, float(P[2]) * tint.b / top)
	m.set_shader_parameter("col", c.lerp(p, pale))
	m.set_shader_parameter("vary", vary)
	m.set_shader_parameter("warm", warm)
	m.set_shader_parameter("grime", grime)
	m.set_shader_parameter("course", course)
	m.set_shader_parameter("house_r", r)
	m.set_shader_parameter("detail_tex", load("res://textures/plaster_detail.jpg"))
	m.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	return m


## H2: a Level 1 house's trims, corner stones and foot, put into its materials by slot (and "slot@node" where one part differs).
static func level1_trims(km: Dictionary, spec: Dictionary, wall: ShaderMaterial) -> void:
	level1_ready()
	var L := level1
	var wealth := str(spec.get("wealth", "middle"))
	var t: Color = spec.bare_tint
	var H := level1_house(int(spec.get("seed", 0)))
	var g := float(L.trims.grime[wealth])
	var trim := level1_dressed(t, float(L.trims.pale), float(L.trims.vary), float(L.trims.warm), g)
	for slot in ["Trim", "Stone", "Sill"]:
		km[slot] = trim
	var both := []
	for level in ["ground_h", "upper_h"]:
		both.append(level1_dressed(t, float(L.corners.pale[wealth]), float(L.corners.vary), float(L.corners.warm), g, Kit.dim(level) / 8.0, H.r))
	km["Trim@Quoins"] = both
	if bool(L.foot[wealth]):
		var foot: ShaderMaterial = wall.duplicate()
		foot.set_shader_parameter("built_b", Vector4(50.0, float(L.foot_scale) * 1.25, float(L.damp), 0.0))
		foot.set_shader_parameter("built_grey", float(L.foot.grey))
		foot.set_shader_parameter("built_moss", float(L.foot.moss))
		km["Stone@Plinth"] = foot


## D7: the low foot round a painted house's walls, in the stone its base is of (it was a grey band).
static func level1_foot(origin: String, seed: int, base_y: float) -> ShaderMaterial:
	var m := level1_bare(origin, seed)
	var F: Dictionary = level1.painted_foot
	m.set_shader_parameter("base_y", base_y)
	m.set_shader_parameter("top_y", base_y + 50.0)
	m.set_shader_parameter("built_b", Vector4(50.0, float(F.scale), float(level1.damp), 0.0))
	m.set_shader_parameter("built_grey", float(F.grey))
	m.set_shader_parameter("built_moss", float(F.moss))
	return m


## The bare stone wall of a house with this seed, on an island of this stone, by itself.
static func level1_bare(origin: String, seed: int) -> ShaderMaterial:
	level1_ready()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/plaster.gdshader")
	m.set_shader_parameter("detail_tex", load("res://textures/plaster_detail.jpg"))
	m.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	m.set_shader_parameter("bare", 1.0)
	level1_wall(m, {"seed": seed, "bare_tint": level1_tint(origin, Origins.tint(origin, 1.0) * float(Lime.cfg.bare_shade))})
	return m


## H2: what is built of a house by its wealth, handed to the kit as if chosen by hand.
static func level1_spec(spec: Dictionary, base_shows := 0.0) -> void:
	level1_ready()
	var wealth := str(spec.get("wealth", "middle"))
	spec["quoins"] = true
	spec["plinth"] = bool(level1.foot[wealth]) and base_shows < float(level1.foot.up_to)      # (on a slope the wall itself carries on down)
	spec["joint_quoins"] = true
	spec["plain_poor"] = wealth == "poor"
	if not bool(level1.string_course[wealth]):
		spec["string_course"] = false


## H2: the materials of the base under houses of one island's stone and one of the walls: the bare walls' own stone (D7: at every level).
## stairs (D7): the same for the outside stairs up to a door: their sides are the wall's stone, their tops the worked stone of its trims.
static func level1_base(km: Dictionary, origin: String, which: int, stairs := false) -> Dictionary:
	level1_ready()
	var L := level1
	var t := level1_tint(origin, Origins.tint(origin, 1.0) * float(Lime.cfg.bare_shade))
	var wm := ShaderMaterial.new()
	wm.shader = load("res://shaders/plaster.gdshader")
	for k in [["detail_tex", "plaster_detail.jpg"], ["noise_tex", "noise.png"]]:
		wm.set_shader_parameter(k[0], load("res://textures/" + k[1]))
	wm.set_shader_parameter("bare", 1.0)
	level1_wall(wm, {"seed": 0, "bare_tint": t})
	wm.set_shader_parameter("bare_tint", t)
	wm.set_shader_parameter("built_inst", 1.0)
	var w: Dictionary = L.walls[which]
	wm.set_shader_parameter("built_m", 1.0 / float(w.metres))
	wm.set_shader_parameter("brick_tex", load("res://textures/" + str(w.colour)))
	wm.set_shader_parameter("stone_nrm", load("res://textures/" + str(w.bumps)))
	var out := km.duplicate()
	out["Rubble"] = wm
	out["Stone"] = level1_dressed(t, float(L.trims.pale), float(L.trims.vary), float(L.trims.warm), float(L.trims.grime.middle))
	out["Rubble@Quoin"] = level1_dressed(t, float(L.corners.pale.middle), float(L.corners.vary), float(L.corners.warm), float(L.trims.grime.middle), 0.34)
	if stairs:                                                    # (the pieces carry the grey of v1.24 in their corners' own colours: made up for here)
		var top := level1_dressed(t, float(L.stairs.pale), float(L.trims.vary), float(L.trims.warm), float(L.trims.grime.middle))
		out["Stone"] = top
		var c: Color = top.get_shader_parameter("col")
		var was: Array = L.stairs.was
		top.set_shader_parameter("col", Color(c.r / float(was[0]), c.g / float(was[1]), c.b / float(was[2])))
		wm.set_shader_parameter("built_moss", float(L.stairs.moss))
	return out
