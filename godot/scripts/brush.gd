class_name Brush
extends RefCounted
## BRUSH1 (30 Dec 2026): brush marks on the painted walls (shaders/brush.gdshaderinc). Here: the numbers for all walls together, and every house's own
## hand from its seed. Drawing only; numbers in data/brush.json. The wall's colour (`tint`) is not touched, so it can be set at any time without this.

static var cfg := {}
static var on := true


static func ready() -> void:
	if not cfg.is_empty():
		return
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/brush.json"))
	on = Quality.choice("brush") == "now"                     # Menu, Graphics; Quality calls turn() after another choice
	RenderingServer.global_shader_parameter_set(&"brush_tex", load("res://textures/" + str(cfg.picture.file)))
	apply()


static func settings() -> Dictionary:
	ready()
	return cfg


## The numbers all walls share, put on the card: after `on` or a number of cfg has changed. Nothing is built again.
static func apply() -> void:
	var P: Dictionary = cfg.picture
	RenderingServer.global_shader_parameter_set(&"brush_k", Vector4(float(cfg.strength) if on else 0.0, float(cfg.lighter), float(cfg.give_back), float(P.steep)))
	RenderingServer.global_shader_parameter_set(&"brush_m", Vector4(1.0 / float(P.long), 1.0 / float(P.wide), float(cfg.fade.from), float(cfg.fade.to)))


static func turn(yes: bool) -> void:
	ready()
	on = yes
	apply()


## Who painted this house, and how: {way, second: degrees from level; depth; size; shared; at}. The same seed, the same hand.
static func of(seed: int, wear: float) -> Dictionary:
	ready()
	var H: Dictionary = cfg.house
	var r := func(what: String) -> float: return float(absi(hash([seed, "brush", what])) % 10007) / 10006.0
	var span := func(k: String) -> float: return lerpf(float(H[k][0]), float(H[k][1]), r.call(k))
	var way: float = span.call("way")
	var second: float = way + float(span.call("cross"))
	if r.call("side") < 0.5:
		way = -way
		second = -second
	return {"way": way, "second": second, "size": span.call("size"), "shared": span.call("shared"), "at": r.call("at"),
		"depth": lerpf(float(H.fresh), float(H.worn), clampf(wear, 0.0, 1.0)) * (1.0 + (r.call("depth") * 2.0 - 1.0) * float(H.vary))}


## That hand, put into a wall's material.
static func paint(m: ShaderMaterial, seed: int, wear: float) -> void:
	var h := of(seed, wear)
	var a := deg_to_rad(float(h.way))
	var b := deg_to_rad(float(h.second))
	m.set_shader_parameter("hand_way", Vector4(cos(a), sin(a), cos(b), sin(b)))
	m.set_shader_parameter("hand", Vector4(float(h.depth), float(h.size), float(h.shared), float(h.at)))
