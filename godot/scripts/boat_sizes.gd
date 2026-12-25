class_name BoatSizes
extends RefCounted
## B1 (piazza look plan, 20 Dec 2026): how big each boat model is drawn, as one number. Rules only;
## nothing here draws. data/boats.json `sizes` says which model is shrunk and between which two
## models its length must lie; the lengths are read from data/kit_boats.json (size_m.d), so the
## number follows the models. A model with no entry is drawn at its own size (1.0).
## Everything that draws a boat goes through PropKit.add, which multiplies by scale(); everything
## that reads a boat's size (mooring room, the water it needs) multiplies by the same number.

static var _scale := {}       # model or boat kind -> scale
static var _ready := false


static func ready() -> void:
	if _ready:
		return
	_ready = true
	if OS.get_cmdline_user_args().has("--oldtartana"):       # for before-and-after pictures: every model at its own size
		return
	var boats: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/boats.json"))
	var kit: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/kit_boats.json")).groups.boats
	var S: Dictionary = boats.get("sizes", {})
	for kind in S:
		if not (S[kind] is Dictionary):
			continue
		var e: Dictionary = S[kind]
		var model := str(e.get("model", kind))
		var ends: Array = e.get("between", [])
		if not kit.has(model) or ends.size() != 2 or not kit.has(ends[0]) or not kit.has(ends[1]):
			continue
		var own := float(kit[model].size_m.d)
		var a := float(kit[ends[0]].size_m.d)
		var b := float(kit[ends[1]].size_m.d)
		var want := a + (b - a) * float(e.get("share", 0.5))
		var k := want / own if own > 0.0 else 1.0
		_scale[model] = k
		_scale[str(kind)] = k


## The scale a boat model (or a boat kind) is drawn at: 1.0 unless boats.json `sizes` shrinks it.
static func scale(model: String) -> float:
	ready()
	return float(_scale.get(model, 1.0))


## A model's length in metres as drawn.
static func length(model: String) -> float:
	ready()
	var kit: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/kit_boats.json")).groups.boats
	return float(kit[model].size_m.d) * scale(model) if kit.has(model) else 0.0
