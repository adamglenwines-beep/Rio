class_name Island
extends RefCounted
## A pre-made island (island-run-plan.md, I1). The ground is a fixed file made once by
## tools/island/make_island.py; this only reads it. No drawing here: main.gd draws the ground,
## PlotField asks for heights. Numbers: data/islands/<name>.json.

static var cfg := {}
static var n := 0                         # points across (and down)
static var half := 192.0
static var cell := 1.0
static var h := PackedFloat32Array()      # height before terraces (under 0 in the sea)
static var tw := PackedFloat32Array()     # how terraced, 0 to 1
static var sd := PackedFloat32Array()     # metres to the coast, + on land, - at sea


static func ready(name := "capraia") -> bool:
	if n > 0:
		return true
	var path := "res://data/islands/%s.json" % name
	if not FileAccess.file_exists(path):
		return false
	cfg = JSON.parse_string(FileAccess.get_file_as_string(path))
	half = float(cfg.half)
	cell = float(cfg.cell)
	var m := int(round(2.0 * half / cell)) + 1
	var bytes := FileAccess.get_file_as_bytes("res://data/islands/" + str(cfg.file))
	if bytes.size() != m * m * 12:
		push_error("Island file %s is %d bytes, expected %d" % [cfg.file, bytes.size(), m * m * 12])
		return false
	h = bytes.slice(0, m * m * 4).to_float32_array()
	tw = bytes.slice(m * m * 4, m * m * 8).to_float32_array()
	sd = bytes.slice(m * m * 8, m * m * 12).to_float32_array()
	n = m
	return true


static func _at(a: PackedFloat32Array, x: float, z: float, outside: float) -> float:
	var fx := (x + half) / cell
	var fz := (z + half) / cell
	if fx < 0.0 or fz < 0.0 or fx >= n - 1 or fz >= n - 1:
		return outside
	var ix := int(fx)
	var iz := int(fz)
	var k := iz * n + ix
	var tx := fx - ix
	var tz := fz - iz
	return lerpf(lerpf(a[k], a[k + 1], tx), lerpf(a[k + n], a[k + n + 1], tx), tz)


## As PlotField.valley_parts: x = the smooth height, y = how terraced, z = 1 (the coast is
## already in the height).
static func parts(x: float, z: float) -> Vector3:
	if n == 0 and not ready():
		return Vector3(0, 0, 1)
	return Vector3(_at(h, x, z, -float(cfg.sea_depth)), _at(tw, x, z, 0.0), 1.0)


## Metres to the coast: + on land, - at sea.
static func coast(x: float, z: float) -> float:
	if n == 0 and not ready():
		return -1000.0
	return _at(sd, x, z, -1000.0)


## The way out to sea from a spot (a unit vector on plan), from the coast distances.
static func seaward(x: float, z: float) -> Vector2:
	var g := Vector2(coast(x - 2.0, z) - coast(x + 2.0, z), coast(x, z - 2.0) - coast(x, z + 2.0))
	return g.normalized() if g.length() > 1e-5 else Vector2(1, 0)


## The resources of one kind: [{kind, name, at: Vector2, radius, ...}].
static func resources(kind := "") -> Array:
	var out := []
	if n == 0 and not ready():
		return out
	for r in cfg.resources:
		if kind == "" or r.kind == kind:
			var c: Dictionary = r.duplicate()
			c["at"] = Vector2(r.at[0], r.at[1])
			out.append(c)
	return out
