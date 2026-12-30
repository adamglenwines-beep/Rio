class_name Island
extends RefCounted
## The pre-made islands (island-run-plan.md, I1; weekend-run-plan.md, J1). Each island's ground
## is a fixed file made once by tools/island/make_island.py; this only reads it. No drawing
## here: main.gd draws the ground, PlotField asks for heights. Numbers: data/islands/<name>.json.
##
## One sea holds several islands (J1, data/sea.json). The home island (Capraia) sits at 0, 0 as
## it always did; every other island has its own middle point in the sea, and everything this
## class hands out (heights, coast distances, resources, springs, sites) is in the sea's
## metres. A spot belongs to the island whose square of ground it is in; outside every square
## is open sea. The home island's own grid is still in `cfg`, `n`, `half`, `h`, `tw`, `sd`.

static var cfg := {}
static var n := 0                         # points across (and down)
static var half := 192.0
static var cell := 1.0
static var h := PackedFloat32Array()      # height before terraces (under 0 in the sea)
static var tw := PackedFloat32Array()     # how terraced, 0 to 1
static var sd := PackedFloat32Array()     # metres to the coast, + on land, - at sea

static var sea := {}                      # data/sea.json
static var isles: Array = []              # every island in the sea, the home island first: {name, cfg, at, half, cell, n, h, tw, sd, stand_in, shift: [Vector2, Vector2]}
static var only_home := false             # --oneisland: the home island alone, as before J1
static var _packs := [{}, {}]             # where the islands' squares sit in the shared ground maps (see pack)


## K7, step 4: do the islands start with the terraces and fields their files hold? (data/ground.json -> start_terraces; no: the player builds them.)
static func old_terraces() -> bool:
	return bool(_ground().start_terraces.on)


static func _ground() -> Dictionary:
	if _gr.is_empty():
		_gr = JSON.parse_string(FileAccess.get_file_as_string("res://data/ground.json"))
		NT = _gr.terraces_natural
	return _gr


static func ready(name := "") -> bool:
	if n > 0:
		return true
	if name == "":                                            # CT1: the land this game stands on (scripts/lands.gd): Capraia, or another in its place
		Lands.ready()
		name = Lands.home
	var home := _load(name, {})
	if home.is_empty():
		return false
	cfg = home.cfg
	half = home.half
	cell = home.cell
	h = home.h
	tw = home.tw
	sd = home.sd
	n = home.n
	home["at"] = Vector2.ZERO
	isles = [home]
	_packs = [{}, {}]
	var path := "res://data/sea.json"
	if FileAccess.file_exists(path):
		sea = JSON.parse_string(FileAccess.get_file_as_string(path))
		if bool(sea.get("on", true)) and not only_home:
			for e in sea.get("islands", []):
				if str(e.name) == name or str(e.name) == str(sea.home):   # (CT1: another land lies where Capraia lies)
					continue
				var s := _load(str(e.name), e.get("stand_in", {}))
				if s.is_empty():
					continue
				s["at"] = Vector2(e.at[0], e.at[1])
				isles.append(s)
		sea["home"] = name
	for i in isles.size():
		isles[i]["shift"] = [_shift(i, 0), _shift(i, 1)]
	return true


## Forget everything read (the tests use it to start again with other settings).
static func reset() -> void:
	n = 0
	isles = []
	cfg = {}
	sea = {}
	_packs = [{}, {}]
	PlotField.forget_heights()


## One island's ground from its file. Where the file is missing and sea.json gives a `stand_in`
## for it, a plain low mound of that size is made instead (J1: a place in the sea before the
## real ground exists).
static func _load(name: String, stand_in: Dictionary) -> Dictionary:
	var path := "res://data/islands/%s.json" % name
	if not FileAccess.file_exists(path):
		return _stand_in(name, stand_in)
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not old_terraces():                                    # K7, step 4: nor the fields that were on them
		c["resources"] = (c.get("resources", []) as Array).filter(func(r) -> bool: return not _ground().start_terraces.with.has(r.kind))
	var hw := float(c.half)
	var cl := float(c.cell)
	var m := int(round(2.0 * hw / cl)) + 1
	var fname := str(c.file)
	if sea_shelf() and FileAccess.file_exists("res://data/islands/" + fname.get_basename() + "_sea1.bin"):
		fname = fname.get_basename() + "_sea1.bin"           # SEA1: the gentler shallows round Cala (tools/island/sea_floor.py shelf_spots)
	var bytes := FileAccess.get_file_as_bytes("res://data/islands/" + fname)
	if bytes.size() != m * m * 12:
		push_error("Island file %s is %d bytes, expected %d" % [c.file, bytes.size(), m * m * 12])
		return {}
	var baked := _bake_natural(bytes.slice(0, m * m * 4).to_float32_array(), bytes.slice(m * m * 4, m * m * 8).to_float32_array(), m, cl, hw, float(name.hash() % 97))   # L3
	return {"name": name, "cfg": c, "half": hw, "cell": cl, "n": m, "stand_in": false,
		"h": baked[0],
		"tw": baked[1],
		"sd": bytes.slice(m * m * 8, m * m * 12).to_float32_array()}


static func _stand_in(name: String, S: Dictionary) -> Dictionary:
	if S.is_empty():
		return {}
	var hw := float(S.half)
	var m := int(round(2.0 * hw)) + 1
	var depth := float(S.get("sea_depth", 4.0))
	var rad := float(S.radius)
	var top := float(S.height)
	var beach := float(S.get("beach", 12.0))
	var hh := PackedFloat32Array()
	var tt := PackedFloat32Array()
	var dd := PackedFloat32Array()
	hh.resize(m * m)
	tt.resize(m * m)
	dd.resize(m * m)
	for iz in m:
		for ix in m:
			var d := rad - Vector2(ix - hw, iz - hw).length()        # metres to the coast, + on land
			dd[iz * m + ix] = d
			hh[iz * m + ix] = clampf(d / beach, -1.0, 1.0) * (top if d > 0.0 else depth)
	var c := {"name": str(S.get("label", name.capitalize() + " (stand-in)")), "half": hw, "cell": 1.0, "sea_depth": depth,
		"start_view": S.get("start_view", [0, 2, 0, 20, -36, 160, 44]), "sites": {}, "resources": [], "springs": []}
	return {"name": name, "cfg": c, "half": hw, "cell": 1.0, "n": m, "stand_in": true, "h": hh, "tw": tt, "sd": dd}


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


## The same for any island: the value of one of its grids at a spot in the sea's metres.
static func _at_of(s: Dictionary, a: PackedFloat32Array, x: float, z: float) -> float:
	var m: int = s.n
	var fx: float = (x - s.at.x + s.half) / s.cell
	var fz: float = (z - s.at.y + s.half) / s.cell
	var ix := clampi(int(fx), 0, m - 2)
	var iz := clampi(int(fz), 0, m - 2)
	var k := iz * m + ix
	var tx := clampf(fx - ix, 0.0, 1.0)
	var tz := clampf(fz - iz, 0.0, 1.0)
	return lerpf(lerpf(a[k], a[k + 1], tx), lerpf(a[k + m], a[k + m + 1], tx), tz)


## Which island's square of ground a spot is in: its place in `isles` (0 = the home island),
## or -1 for the open sea between them.
static func which(x: float, z: float) -> int:
	if n == 0 and not ready():
		return -1
	if absf(x) < half and absf(z) < half:
		return 0
	for i in range(1, isles.size()):
		var s: Dictionary = isles[i]
		if absf(x - s.at.x) < s.half and absf(z - s.at.y) < s.half:
			return i
	return -1


## An island's place in `isles` by its file name ("giannutri"), or -1.
static func index_of(name: String) -> int:
	if n == 0 and not ready():
		return -1
	for i in isles.size():
		if str(isles[i].name) == name:
			return i
	return -1


## As PlotField.valley_parts: x = the smooth height, y = how terraced, z = 1 (the coast is
## already in the height).
static func parts(x: float, z: float) -> Vector3:
	if n == 0 and not ready():
		return Vector3(0, 0, 1)
	if isles.size() > 1 and (absf(x) >= half or absf(z) >= half):
		var i := which(x, z)
		if i > 0:
			var s: Dictionary = isles[i]
			return Vector3(_at_of(s, s.h, x, z), _at_of(s, s.tw, x, z), 1.0)
	return Vector3(_at(h, x, z, -float(cfg.sea_depth)), _at(tw, x, z, 0.0), 1.0)


## L3: natural terraces (data/ground.json -> terraces_natural). An island's file cuts its
## terraces at even heights with one strength, which reads as ruled lines. As the file is
## read, its two grids are reworked once: the height the walls follow is nudged by slow waves,
## so each wall wanders along the contour; walls are lower on gentle ground and where a second
## wave says so; and where the terraces fade out their edge wanders and tapers, so runs end
## raggedly. Everything that reads the ground (the mesh, the wall pieces, the rules) reads
## these grids, so all get the same answer. Returns [height grid, terrace grid].
static var NT := {}
static var _gr := {}                       # data/ground.json
static var natural_ms := 0
static func _bake_natural(hh: PackedFloat32Array, tt: PackedFloat32Array, m: int, cl: float, hw: float, phase: float) -> Array:
	if not old_terraces():                                    # K7, step 4: the hill as it was before terraces, and nowhere terraced
		var none := PackedFloat32Array()
		none.resize(m * m)
		return [hh, none]
	var t0 := Time.get_ticks_msec()
	var h2 := hh.duplicate()
	var t2 := tt.duplicate()
	var wob := float(NT.wobble)
	var gentle := float(NT.gentle)
	var span := maxf(0.001, float(NT.steep) - gentle)
	var low := float(NT.low_wall)
	var vary := float(NT.vary)
	var edge_most := float(NT.edge)
	var taper := float(NT.taper)
	var e := maxi(1, int(round(float(NT.slope_span) / cl)))
	for iz in range(e, m - e):
		var z := iz * cl - hw + phase
		for ix in range(e, m - e):
			var k := iz * m + ix
			var s := tt[k]
			if s <= 0.0:
				continue
			var x := ix * cl - hw + phase * 0.7
			var w := (sin(x * 0.071 + z * 0.043) + 0.6 * sin(x * 0.153 - z * 0.117 + 1.7) + 0.3 * sin(x * 0.31 + z * 0.27 + 0.6)) / 1.9
			h2[k] = hh[k] + wob * w * minf(1.0, s * 2.0)
			var gx := hh[k + e] - hh[k - e]
			var gz := hh[k + e * m] - hh[k - e * m]
			var steep := clampf((sqrt(gx * gx + gz * gz) / (2.0 * e * cl) - gentle) / span, 0.0, 1.0)
			var v := 0.5 + 0.5 * sin(x * 0.09 - z * 0.13 + 2.1)
			var edge := edge_most * (0.5 + 0.5 * sin(x * 0.21 + z * 0.19) * sin(x * 0.13 - z * 0.17 + 0.9))
			t2[k] = s * lerpf(low, 1.0, steep) * lerpf(1.0 - vary, 1.0, v) * smoothstep(edge, edge + taper, s)
	natural_ms += Time.get_ticks_msec() - t0
	return [h2, t2]


## Metres to the coast: + on land, - at sea.
static func coast(x: float, z: float) -> float:
	if n == 0 and not ready():
		return -1000.0
	if isles.size() > 1 and (absf(x) >= half or absf(z) >= half):
		var i := which(x, z)
		if i > 0:
			return _at_of(isles[i], isles[i].sd, x, z)
	return _at(sd, x, z, -1000.0)


## The way out to sea from a spot (a unit vector on plan), from the coast distances.
static func seaward(x: float, z: float) -> Vector2:
	var g := Vector2(coast(x - 2.0, z) - coast(x + 2.0, z), coast(x, z - 2.0) - coast(x, z + 2.0))
	return g.normalized() if g.length() > 1e-5 else Vector2(1, 0)


## The resources of one kind, on every island (or on island `isle` alone):
## [{kind, name, at: Vector2 in the sea's metres, radius, isle, ...}].
static func resources(kind := "", isle := -1) -> Array:
	var out := []
	if n == 0 and not ready():
		return out
	for i in isles.size():
		if isle >= 0 and i != isle:
			continue
		var s: Dictionary = isles[i]
		for r in s.cfg.get("resources", []):
			if kind == "" or r.kind == kind:
				var c: Dictionary = r.duplicate()
				c["at"] = Vector2(r.at[0], r.at[1]) + s.at
				c["isle"] = i
				out.append(c)
	return out


## The springs the islands' own files list (`springs`: [[x, z], ...] in the island's own
## metres), in the sea's metres. The home island's springs are in data/households.json, as
## they were before there was a second island, and are not repeated here.
static func springs(isle := -1) -> Array:
	var out := []
	if n == 0 and not ready():
		return out
	for i in isles.size():
		if isle >= 0 and i != isle:
			continue
		for q in isles[i].cfg.get("springs", []):
			out.append(Vector2(q[0], q[1]) + isles[i].at)
	return out


## The named places (coves) of every island: [{key, at: Vector2, label, town_name, isle}].
static func sites(isle := -1) -> Array:
	var out := []
	if n == 0 and not ready():
		return out
	for i in isles.size():
		if isle >= 0 and i != isle:
			continue
		var S: Dictionary = isles[i].cfg.get("sites", {})
		for k in S:
			out.append({"key": k, "at": Vector2(S[k].at[0], S[k].at[1]) + isles[i].at, "label": str(S[k].label),
				"town_name": str(S[k].get("town_name", S[k].label)), "isle": i})
	return out


## An island's opening view in the sea's metres: [x, y, z, yaw, pitch, distance, field of view].
static func start_view(isle := 0) -> Array:
	if n == 0 and not ready():
		return []
	var s: Dictionary = isles[clampi(isle, 0, isles.size() - 1)]
	var v: Array = (s.cfg.start_view as Array).duplicate()
	v[0] = float(v[0]) + s.at.x
	v[2] = float(v[2]) + s.at.y
	return v


# ---------------------------------------------------------------- the shared ground maps
# The game keeps a few top-down maps of the ground (dug-out ground, wear, the shore line).
# With one island each covers that island's square. With several, the squares are packed side
# by side in one map so the sea between them takes no room: the home island's square keeps
# its place (so nothing about it changes) and the others stand in a column to its east.
# which = 0: the squares themselves (dug-out ground, wear). which = 1: each square with
# sea.json's `shore_margin` of sea round it (the shore map).

static func _margin(which_map: int) -> float:
	return float(sea.get("shore_margin", 32.0)) if which_map == 1 else 0.0


## The packed map: {"lo": its corner with the smallest x and z, "size": metres across and down}.
static func pack(which_map: int) -> Dictionary:
	if n == 0 and not ready():
		return {"lo": Vector2.ZERO, "size": Vector2.ZERO}
	if not (_packs[which_map] as Dictionary).is_empty():
		return _packs[which_map]
	var mg := _margin(which_map)
	var h0 := half + mg
	var wide := 0.0
	var down := 0.0
	for i in range(1, isles.size()):
		var w: float = 2.0 * (float(isles[i].half) + mg) + 2.0
		wide = maxf(wide, w)
		down += w
	_packs[which_map] = {"lo": Vector2(-h0, -h0), "size": Vector2(2.0 * h0 + wide, maxf(2.0 * h0, down))}
	return _packs[which_map]


## How far island i's square is moved to reach its place in the packed map (whole metres).
static func _shift(i: int, which_map: int) -> Vector2:
	if i == 0:
		return Vector2.ZERO
	var mg := _margin(which_map)
	var h0 := half + mg
	var z := -h0
	for k in range(1, i):
		z += 2.0 * (float(isles[k].half) + mg) + 2.0
	var hw: float = float(isles[i].half) + mg
	var centre := Vector2(h0 + hw + 1.0, z + hw + 1.0)
	return (centre - (isles[i].at as Vector2)).round()


## A spot in the sea's metres -> the same spot in the packed map. Vector2(INF, INF) where no
## island's square (with its margin, for the shore map) covers it.
static func to_map(p: Vector2, which_map := 0) -> Vector2:
	if isles.size() <= 1:
		return p
	var mg := _margin(which_map)
	if absf(p.x) < half + mg and absf(p.y) < half + mg:
		return p
	for i in range(1, isles.size()):
		var s: Dictionary = isles[i]
		var hw: float = s.half + mg
		if absf(p.x - s.at.x) < hw and absf(p.y - s.at.y) < hw:
			return p + s.shift[which_map]
	return Vector2(INF, INF)


## And back: a spot in the packed map -> the sea's metres (INF, INF between the squares).
static func from_map(q: Vector2, which_map := 0) -> Vector2:
	if isles.size() <= 1:
		return q
	var mg := _margin(which_map)
	if absf(q.x) < half + mg and absf(q.y) < half + mg:
		return q
	for i in range(1, isles.size()):
		var s: Dictionary = isles[i]
		var hw: float = s.half + mg
		var p: Vector2 = q - s.shift[which_map]
		if absf(p.x - s.at.x) < hw and absf(p.y - s.at.y) < hw:
			return p
	return Vector2(INF, INF)


## Which island a spot is on, for Plots.isle_of (-1 = the open sea).
static func which_at(p: Vector2) -> int:
	return which(p.x, p.y)


## v1.274: an island's square of ground, a hair inside its edge, for Plots.rs (nothing if it lies over an earlier one's).
static func box_of(i: int) -> Rect2:
	var out := Rect2()
	for k in i + 1:
		var hw := half if k == 0 else float(isles[k].half)
		var at := Vector2.ZERO if k == 0 else (isles[k].at as Vector2)
		var r := Rect2(at - Vector2(hw, hw), Vector2(hw, hw) * 2.0)
		if k == i:
			out = r
	for k in i:
		var hw := half if k == 0 else float(isles[k].half)
		var at := Vector2.ZERO if k == 0 else (isles[k].at as Vector2)
		if out.intersects(Rect2(at - Vector2(hw, hw), Vector2(hw, hw) * 2.0)):
			return Rect2()
	return out.grow(-0.01)


## What a shader needs to do the same (shaders/isles.gdshaderinc): the islands beyond the home
## one as {"n", "home": the home square's half-width, "box": [Vector4(middle x, middle z,
## half-width, 0)], "shift": [Vector4(x, z, 0, 0)]}.
static func shader_isles(which_map: int) -> Dictionary:
	var mg := _margin(which_map)
	var box := []
	var shift := []
	for i in range(1, isles.size()):
		var s: Dictionary = isles[i]
		box.append(Vector4(s.at.x, s.at.y, s.half + mg, 0.0))
		shift.append(Vector4(s.shift[which_map].x, s.shift[which_map].y, 0.0, 0.0))
	return {"n": box.size(), "home": half + mg, "box": box, "shift": shift}


## SEA1 (roofs and shadows run, 17 Dec 2026): the island files with the gentler shallows round Cala, made by
## tools/island/make_island.py from capraia_source.json -> sea_floor -> shelf_spots, saved as <name>_sea1.bin and
## <name>_sea1_floor.bin. On when data/water.json sea1.on; flag --nosea1. The ground is read when the game
## starts, so the floor cannot be switched while playing (the water's look can: Test tools "Clear sea at Cala").
static var _shelf := -1

static func sea_shelf() -> bool:
	if _shelf < 0:
		var ua := OS.get_cmdline_user_args()
		var on := false
		var w = JSON.parse_string(FileAccess.get_file_as_string("res://data/water.json"))
		if w is Dictionary:
			on = bool(w.get("sea1", {}).get("on", false))
		if "--nosea1" in ua:
			on = false
		_shelf = 1 if on else 0
	return _shelf == 1
