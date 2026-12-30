class_name GroundCover
extends Node3D
## What lies on the open ground round the town (drawing only; no rules):
##  - the wear map: a top-down picture of trodden ground beside lanes, round houses, in back
##    yards. shaders/field.gdshader turns it into pale packed earth.
##  - low plants: tufts of dry grass, leafy weeds and low scrub, scattered where the ground is
##    open and not worn. No trees, vines or crops.
## Rebuilt after every PlotField.refresh(). Numbers: data/ground.json -> wear, plants.

# the wear map covers +-PlotField.CUT_HALF metres, like PlotField's cut map
const CHUNK := 32.0                    # plants are grouped in squares this size so far ones can be skipped

const GroundUse := preload("res://scripts/ground_use.gd")

var field: PlotField
var use: GroundUse                     # LOOK2: how much the ground is used
var use_ways := []                     # (LOOK2b: tracks laid, no way found)
var use_ms := 0.0                      # what the last time took (ground_use.gd), and how many squares were worked out
var use_squares := 0
var ground_mat: ShaderMaterial
var cfg := {}
static var on := true                  # plants shown; kept while the scene is reloaded or switched
var planted := Callable()              # L1: called when the trodden ground is known again
var count := 0                         # plants standing after the last build
var ms := 0                            # how long the last build took
var _wear := PackedByteArray()
var _cells := 0                           # squares across the wear map
var _cells_z := 0                         # and down
var _lo := Vector2.ZERO                   # its corner
var _cell := 1.0
var _noise: Image
var _noise_b := PackedByteArray()        # V3: its first colour, read far quicker than asking the picture for a spot
var _noise_f := PackedFloat32Array()     # what each of the 256 values is as a number from 0 to 1
var _meshes := {}                      # kind -> Array of ArrayMesh (a few shapes each)
var _mat: ShaderMaterial
var _stone_mat: ShaderMaterial          # L1
var _holder := Node3D.new()
var _cand := []                         # see _candidates
var _cand_mid := Vector2.ZERO
var _cands := {}                        # island -> [its town's middle, the candidates round it]
var _cand_land := ""


func _ready() -> void:
	name = "GroundCover"
	add_child(_holder)
	use = GroundUse.new(self)
	_noise = (load("res://textures/noise.png") as Texture2D).get_image()
	if _noise.is_compressed():
		_noise.decompress()
	var one := _noise.duplicate() as Image                    # V3
	one.convert(Image.FORMAT_R8)
	_noise_b = one.get_data()
	for i in 256:
		_noise_f.append(i / 255.0)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/ground_plant.gdshader")
	_mat.set_shader_parameter("sway", float(cfg.plants.sway))
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	_meshes = {"tuft": [], "weed": [], "scrub": [], "bush": []}
	for i in 3:
		_meshes.tuft.append(_blades(rng, 13, 0.36, 0.016, 0.42, Color(0.27, 0.27, 0.15), Color(0.56, 0.51, 0.35)))
		_meshes.weed.append(_blades(rng, 10, 0.15, 0.05, 1.0, Color(0.16, 0.21, 0.11), Color(0.31, 0.37, 0.21)))
		_meshes.scrub.append(_dome(rng, 3))
	LaneStone.plants = {"weed": _meshes.weed, "tuft": _meshes.tuft, "mat": _mat}   # S2: the same weeds grow at the foot of stone walls
	Look.ready()
	var brng := RandomNumberGenerator.new()                  # B1: hillside bushes, a few shapes used again and again
	brng.seed = 991
	for i in int(Look.cfg.get("b1", {}).get("shapes", 4)):
		_meshes.bush.append(_shrub(brng))
	HillGrass.ready()                                         # L1: low spiky shrubs in place of the round ones, and pale stones
	_meshes["scrub_new"] = []
	_meshes["bush_new"] = []
	for i in 4:
		_meshes.scrub_new.append(_spiky(brng, i))
		_meshes.bush_new.append(_spiky(brng, i + 1))
	_meshes.merge(HillPlants.shapes())                        # X3: the real plants of the hills, by the names of their kinds
	_meshes["stone"] = BreakwallStone.rock_meshes()
	_stone_mat = BreakwallStone.rock_material().duplicate()
	var SC: Array = HillGrass.cfg.stones.colour
	_stone_mat.set_shader_parameter("colour", Color(SC[0], SC[1], SC[2]))


## The panel's on/off button for the plants.
var btn: Button                        # Adam's bug 2: a member, so the handler below can reach it

func add_button(box: Control) -> void:
	btn = field._button(box, " Ground plants: on " if on else " Ground plants: off ", "Tufts of dry grass, weeds and low scrub on the open ground. Turn off if the game runs slowly.", func():
		on = not on
		btn.text = " Ground plants: on " if on else " Ground plants: off "
		rebuild())


## Work everything out again from the town as it stands.
func rebuild() -> void:
	_paint_wear()
	use.work()
	replant()


## The second half of rebuild(): the plants, once the trodden ground is known.
## V3 (25 Dec 2026): in a running game a little in each frame; the old plants stand until the new ones are ready.
func replant() -> void:
	know_ground()
	await plant()


## What the plants, the trees and the rocks have to know of the town. (V3, 25 Dec 2026: apart from the planting, which comes last of all now: a tree
## or a rock in the way of a new lane need not wait for it.)
func know_ground() -> void:
	Cliffs.keep_clear(field.services)                       # D4: what is placed makes the ground stand again: known before anything is planted on it
	DrawnGround.town(self)
	if planted.is_valid():                                   # (V3: at once, not when the plants stand: the grass by the camera needs the trodden ground only)
		planted.call()


func plant() -> void:
	var t0 := Time.get_ticks_msec()
	if on:
		if not await _scatter():
			return
	else:
		for c in _holder.get_children():
			c.queue_free()
		count = 0
		_isle_kept = {}
	ms = Time.get_ticks_msec() - t0
	if OS.get_cmdline_user_args().has("--timing"):
		print("Ground cover: %d plants, %d ms" % [count, ms])


## V3 (25 Dec 2026): the new plants take a while. Until they are ready the old ones stand: those that stand where a lane, a house, a yard, a quay
## or a piazza has come since the last time go at once. True: some went, so the ground has to be planted anew, whatever else happens.
var _given := {}                         # the shapes looked at last time

func give_way() -> bool:
	var was := _given
	_given = {}
	var new := []                                             # [box, outline; none: a lane (then its two ends and half its width), or a yard dug into the hill: the town's own maps know them]
	var half: float = field.plots.half_w + 0.5
	for line in field.plots.lines:
		if _is_new(line.pts, was):
			for i in range(1, line.pts.size()):
				new.append([Rect2(line.pts[i - 1], Vector2.ZERO).expand(line.pts[i]).grow(half), PackedVector2Array(), line.pts[i - 1], line.pts[i], field.plots.half_w])
	var outlines := field.plots.houses.map(func(h: Dictionary): return h.poly)
	outlines.append_array(field.quays().standing().map(func(q: Dictionary): return q.poly))
	for s in field.services:
		if Towns.has_piazza(str(s.kind)):
			outlines.append(Towns.piazza(s.at))
		if Stands.has(s):                                      # N26
			outlines.append(s.own_stand.poly)
		if s.has("pools"):                                     # O14
			outlines.append_array(SaltPans.shapes_of(s))
	outlines.append_array(Goats.list.map(func(s): return s.own_plot.poly))      # GOAT1
	for m in field.gaps().Fills.all():                        # N14, N15, FS1
		outlines.append_array(m.floors.map(func(F): return F.poly))
	for r in field.ramps().on_ground():                       # R2: a ramp from a piazza down to the ground
		outlines.append(Ramps.shape(r, 0.0, 0.5))
	for o in outlines:
		if _is_new(o, was):
			new.append([_box(o), PackedVector2Array(o)])
	for y in field.yards:
		if _is_new(y.poly, was):
			new.append([_box(y.poly).grow(0.5), PackedVector2Array()])
	if was.is_empty() or new.is_empty():
		return false
	var any: bool = field.trees != null and field.trees.give_way(new)
	var piece := maxf(CHUNK, HillPlants.widest())             # (X3: the real plants are drawn with larger pieces of ground)
	for isle in _isle_kept:
		var nodes: Array = _isle_kept[isle][1][0]
		var spots: Array = _isle_kept[isle][1][2]
		for k in nodes.size():
			var at: PackedVector2Array = spots[k]
			var c := Vector2(nodes[k].position.x, nodes[k].position.z)
			var chunk := Rect2(c, Vector2.ZERO).grow(piece * 0.5)
			for w in new:
				if not chunk.intersects(w[0]):
					continue
				for i in at.size():
					if (w[0] as Rect2).has_point(at[i]) and (field.plots.lane_at(at[i]) != 0 or field.cut_at(at[i]) if w[1].is_empty() else Geometry2D.is_point_in_polygon(at[i], w[1])):
						(nodes[k].multimesh as MultiMesh).set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
						_isle_kept[isle][0] = -1                    # (its plants are not what they were made from any more)
						any = true
	return any


func _is_new(shape, was: Dictionary) -> bool:
	var key := hash(shape)
	_given[key] = true
	return not was.has(key)


static func _box(shape) -> Rect2:
	var r := Rect2(shape[0], Vector2.ZERO)
	for q: Vector2 in shape:
		r = r.expand(q)
	return r


# ---------------------------------------------------------------- wear

func _stamp(ix: int, iz: int, v: float) -> void:
	if ix >= 0 and iz >= 0 and ix < _cells and iz < _cells_z:
		var i := iz * _cells + ix
		var b := int(clampf(v, 0.0, 1.0) * 255.0)
		if b > _wear[i]:
			_wear[i] = b


## How worn the ground is at a spot, 0 to 1 (from the map; under a house it is 1).
func wear_at(p: Vector2) -> float:
	var m := PlotField.map_spot(p)
	if is_inf(m.x) or m.x < _lo.x or m.y < _lo.y:
		return 0.0
	var ix := int((m.x - _lo.x) / _cell)
	var iz := int((m.y - _lo.y) / _cell)
	if ix >= _cells or iz >= _cells_z:
		return 0.0
	return _wear[iz * _cells + ix] / 255.0


func _paint_wear() -> void:
	var W: Dictionary = cfg.wear
	_cell = float(W.cell)
	var mr := PlotField.maps_rect()                          # with several islands: their squares side by side (J1)
	_lo = mr.position
	_cells = int(mr.size.x / _cell)
	_cells_z = int(mr.size.y / _cell)
	_wear = PackedByteArray()
	_wear.resize(_cells * _cells_z)
	var plots := field.plots
	# beside lanes: full at the lane edge, fading over lane_reach
	var reach := float(W.lane_reach)
	var r_out: float = plots.half_w + reach
	var rc := int(ceil(r_out / _cell))
	var lane_pts := []                                       # v1.274: the lanes' part is kept until a lane changes
	for line in plots.lines:
		lane_pts.append(line.pts)
	var lkey := hash([lane_pts, plots.half_w, mr, W])
	var lanes_kept := lkey == _lane_wear_key and _lane_wear.size() == _wear.size()
	if lanes_kept:
		_wear = _lane_wear.duplicate()
	for line in ([] if lanes_kept else plots.lines):
		var pts: PackedVector2Array = line.pts
		var last := Vector2(1e9, 1e9)
		for p in pts:
			if p.distance_to(last) < _cell * 0.9:
				continue
			last = p
			var pm := PlotField.map_spot(p)
			if is_inf(pm.x):
				continue
			var cx := int((pm.x - _lo.x) / _cell)
			var cz := int((pm.y - _lo.y) / _cell)
			for dz in range(-rc, rc + 1):
				for dx in range(-rc, rc + 1):
					var q := Vector2((cx + dx + 0.5) * _cell + _lo.x, (cz + dz + 0.5) * _cell + _lo.y)
					var d := q.distance_to(pm) - plots.half_w
					_stamp(cx + dx, cz + dz, float(W.lane) * (1.0 - smoothstep(0.0, reach, d)))
	if not lanes_kept:
		_lane_wear_key = lkey
		_lane_wear = _wear.duplicate()
	_stamps_now = {}
	# round houses, and under them
	var hr := float(W.house_reach)
	for h in plots.houses:
		_stamp_poly(h.poly, hr, float(W.house), 1.0)
	for q in field.services:                                 # Q1: a quay is paved too, and its stones have a little earth beside them
		if str(q.kind) != "quay" or not q.has("poly"):         # (W1: where one is marked out the ground is cleared as well)
			continue
		var g := Geometry2D.offset_polygon(PackedVector2Array(q.poly), 0.35)
		var poly: PackedVector2Array = g[0] if not g.is_empty() else PackedVector2Array(q.poly)
		var m := PlotField.map_spot(q.at)
		if is_inf(m.x):
			continue
		var sh: Vector2 = m - (q.at as Vector2)
		var rq := float(q.far) + 0.5
		for iz in range(int((m.y - rq - _lo.y) / _cell), int((m.y + rq - _lo.y) / _cell) + 2):
			for ix in range(int((m.x - rq - _lo.x) / _cell), int((m.x + rq - _lo.x) / _cell) + 2):
				if Geometry2D.is_point_in_polygon(Vector2((ix + 0.5) * _cell + _lo.x, (iz + 0.5) * _cell + _lo.y) - sh, poly):
					_stamp(ix, iz, 1.0)
	# a town's piazza: paved, nothing grows (W1)
	for s in field.services:
		if Towns.has_piazza(str(s.kind)):
			_stamp_poly(Towns.piazza(s.at), 1.5, 1.0, 1.0)
		if Stands.has(s):                                       # N26: on a building's terrace
			_stamp_poly(Array(s.own_stand.poly), float(Stands.cfg.worn), 1.0, 1.0)
		for q in SaltPans.shapes_of(s) if s.has("pools") else []:   # O14: under salt pans
			_stamp_poly(q, 0.9, 1.0, 1.0)
		if not (s.get("land", []) as Array).is_empty():         # G5: under the slope up to a breakwall
			_stamp_poly(s.land, 0.8, 1.0, 1.0)
	for s in Goats.list:                                      # GOAT1: goats keep the grass of their pen short
		_stamp_poly(Array(s.own_plot.poly), 0.4, float(Goats.cfg.pen.grazed), float(Goats.cfg.pen.grazed))
	for m in field.gaps().Fills.all():                       # N14, N15: filled gaps; FS1: the ground round placed buildings
		for F in m.floors:
			_stamp_poly(Array(F.poly), float(field.gaps().Fills.cfg.ground.worn), 1.0, 1.0)
	Ramps.ready()
	for r in field.ramps().on_ground():                      # R2: under a ramp from a piazza down to the ground, and trodden before its foot
		_stamp_poly(Array(Ramps.outer(r, float(Ramps.cfg.open.worn_foot), float(Ramps.cfg.open.beside))), float(Ramps.cfg.open.worn), 1.0, 1.0)
	for q in field.presses().rounds():                       # O2: under a mill and a screw press
		_stamp_poly(q, 0.7, 1.0, 1.0)
	# back yards dug into the hill
	for y in field.yards:
		_stamp_poly(y.poly, 1.0, float(W.yard), float(W.yard))
	_stamps = _stamps_now
	var P: Array = field.banks.paint(_wear, _cells, _lo, _cell)      # KA3: nothing grows on the earth beside steps; and how near an edge with open earth is
	_wear = P[0]
	if ground_mat:
		var img := Image.create_from_data(_cells, _cells_z, false, Image.FORMAT_R8, _wear)
		img.convert(Image.FORMAT_RG8)                         # (its second half: 0 = no edge near by)
		if not (P[1] as Dictionary).is_empty():
			var both := img.get_data()
			for c: int in P[1]:
				both[c * 2 + 1] = int(clampf(P[1][c], 0.0, 1.0) * 255.0)
			img.set_data(_cells, _cells_z, false, Image.FORMAT_RG8, both)
		field.banks.to_shader(ground_mat)
		ground_mat.set_shader_parameter("wear_tex", ImageTexture.create_from_image(img))
		ground_mat.set_shader_parameter("wear_rect", Vector4(mr.position.x, mr.position.y, 1.0 / mr.size.x, 1.0 / mr.size.y))


## Wear inside a shape (`inner`) and fading over `reach` metres outside it (from `edge`).
var _lane_wear := PackedByteArray()
var _lane_wear_key := 0
var _stamps := {}                # v1.274: the squares each shape wears, [places, how much], kept from the last time
var _stamps_now := {}
func _stamp_poly(poly: Array, reach: float, edge: float, inner: float) -> void:
	var key := hash([poly, reach, edge, inner, _cell, _lo, _cells, _cells_z])
	if not _stamps.has(key):
		_stamps[key] = _poly_stamps(poly, reach, edge, inner)
	var st: Array = _stamps[key]
	_stamps_now[key] = st
	var at: PackedInt32Array = st[0]
	var by: PackedByteArray = st[1]
	for k in at.size():
		if by[k] > _wear[at[k]]:
			_wear[at[k]] = by[k]


func _poly_stamps(poly: Array, reach: float, edge: float, inner: float) -> Array:
	var at := PackedInt32Array()
	var by := PackedByteArray()
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	for q in poly:
		lo = lo.min(q)
		hi = hi.max(q)
	var n := poly.size()
	var whole := PackedVector2Array(poly)                     # (Plots._inside is only right for shapes without hollow corners: grass stood in filled gaps)
	var m0 := PlotField.map_spot(poly[0])
	if is_inf(m0.x):
		return [at, by]
	var sh: Vector2 = m0 - poly[0]                            # the whole shape is on one island
	for iz in range(int((lo.y + sh.y - reach - _lo.y) / _cell), int((hi.y + sh.y + reach - _lo.y) / _cell) + 1):
		for ix in range(int((lo.x + sh.x - reach - _lo.x) / _cell), int((hi.x + sh.x + reach - _lo.x) / _cell) + 1):
			if ix < 0 or iz < 0 or ix >= _cells or iz >= _cells_z:
				continue
			var p := Vector2((ix + 0.5) * _cell + _lo.x, (iz + 0.5) * _cell + _lo.y) - sh
			if Geometry2D.is_point_in_polygon(p, whole):
				at.append(iz * _cells + ix)
				by.append(int(clampf(inner, 0.0, 1.0) * 255.0))
				continue
			var d := 1e9
			for i in n:
				d = minf(d, Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % n]).distance_to(p))
			if d < reach:
				at.append(iz * _cells + ix)
				by.append(int(clampf(edge * (1.0 - smoothstep(0.0, reach, d)), 0.0, 1.0) * 255.0))
	return [at, by]


# ---------------------------------------------------------------- plants

func _noise_at(u: float, v: float) -> float:
	var w := _noise.get_width()
	var h := _noise.get_height()
	return _noise_f[_noise_b[posmod(int(floor(v * h)), h) * w + posmod(int(floor(u * w)), w)]]


## Every spot a plant could stand, worked out once for this land and this middle point: where
## the ground suits it (not rock, sand or a terrace wall), which plant, how big, what colour.
## The town does not come into it, so the same plants stay put as the town changes.
## V3 (25 Dec 2026): this takes 2 seconds and more for one island, whenever its town's middle has moved to another square of 32 m. It is done row by row
## and remembers how far it is, so that a change of the town in the meantime does not make it begin again. False: broken off, to go on next time.
var _cand_work := {}                     # {"for": what it is for, "list": spots so far, "part": plants, bushes or stones, "row": the next one, "rng"}

func _candidates(mid: Vector2, me: int) -> bool:
	var what := [mid, PlotField.land]
	if _cand_work.get("for", []) != what:
		_cand_work = {"for": what, "list": [], "part": 0, "row": 0, "rng": null}
	var W := _cand_work
	var parts := [_low_plants, _bushes if Look.b1_on and PlotField.hill else Callable(), _stones if PlotField.hill and PlotField.land != "valley" else Callable()]
	while int(W.part) < parts.size():
		_cand = W.list
		if not (parts[W.part] as Callable).is_valid() or (parts[W.part] as Callable).call(mid, W):
			W.part += 1
			W.row = 0
			W.rng = null
		if field.pace.over() and await field.pace.gone("plants", me):
			return false
	_cand_mid = mid
	_cand_land = PlotField.land
	_cand = W.list
	_cand_work = {}
	return true


## The random numbers of a part, and the row it is at.
static func _row_rng(W: Dictionary, number: int) -> RandomNumberGenerator:
	if W.rng == null:
		W.rng = RandomNumberGenerator.new()
		W.rng.seed = number
	return W.rng


## Tufts, weeds and scrub: the next rows, until the time is up. True: all done.
func _low_plants(mid: Vector2, W: Dictionary) -> bool:
	var P: Dictionary = cfg.plants
	var scale_n := float(P.web_scale) if OS.has_feature("web") else 1.0
	var step := 1.0 / sqrt(float(P.per_m2) * scale_n)        # one try per square of this size
	var extent := float(P.extent)
	var fade := float(P.fade)
	var valley := PlotField.land == "valley" or PlotField.land == "island"
	var rng := _row_rng(W, 4242)
	var nx := int(2.0 * (extent + fade) / step)
	for iz in range(W.row, nx):
		if iz > int(W.row) and field.pace.over():
			W.row = iz
			return false
		for ix in nx:
			var p := mid + Vector2((ix + rng.randf()) * step - extent - fade, (iz + rng.randf()) * step - extent - fade)
			var k := rng.randf()
			var k2 := rng.randf()
			var dm := p.distance_to(mid)
			if dm > extent and k2 > 1.0 - (dm - extent) / fade:
				continue
			if not PlotField.on_maps(p):
				continue
			# what the ground is like here, from the same noise the ground shader uses
			var clump := _noise_at(p.x * 0.07 + 0.2, p.y * 0.07 + 0.6)        # plants grow in drifts, not evenly
			var patch := _noise_at(p.x * 0.031 + 0.5, p.y * 0.031 + 0.2)      # the dark scrub patches of the valley
			var scrubby := float(P.scrub) * (smoothstep(0.5, 0.68, patch) * 3.0 + 0.25)
			if k >= scrubby and clump <= 0.36 + 0.2 * k2:                     # V3: neither one nor the other, however dry it is
				continue
			var dry := clampf(smoothstep(0.35, 0.65, _noise_at(p.x * 0.011, p.y * 0.011)) + smoothstep(0.55, 0.8, _noise_at(p.x * 0.09 + 0.37, p.y * 0.09 + 0.11)) * 0.6, 0.0, 1.0)
			var kind := ""
			if k < scrubby * (1.0 - 0.6 * dry):
				kind = "scrub"
			elif clump > 0.36 + 0.2 * k2:
				kind = "tuft" if rng.randf() < 0.35 + 0.55 * dry else "weed"
			if kind == "":
				continue
			var y := _height(p.x, p.y)
			if PlotField.hill:
				if valley and y < float(P.min_height):                       # sand and shore
					continue
				var gx := _height(p.x + 0.6, p.y) - _height(p.x - 0.6, p.y)
				var gz := _height(p.x, p.y + 0.6) - _height(p.x, p.y - 0.6)
				var s := Vector2(gx, gz).length() / 1.2
				if 1.0 - 1.0 / sqrt(1.0 + s * s) > float(P.max_steep):      # rock or a terrace wall
					continue
				if valley:
					if PlotField.valley_parts(p.x, p.y).y > 0.5:             # a worked terrace: a few weeds only
						if k2 > float(P.on_terraces):
							continue
						kind = "weed" if k < 0.6 else "tuft"
			var size: float = lerpf(P.size[kind][0], P.size[kind][1], rng.randf() * rng.randf() if kind == "scrub" else rng.randf())
			var col := Color(1, 1, 1)
			if kind == "tuft":      # straw where it is dry, greener where it is not
				col = Color(0.80, 0.86, 0.70).lerp(Color(1.0, 0.96, 0.86), dry) * (0.8 + 0.25 * rng.randf())
			elif kind == "weed":
				col = Color(0.95, 1.0, 0.9).lerp(Color(1.1, 1.0, 0.78), dry * 0.7) * (0.8 + 0.25 * rng.randf())
			else:
				col = Color(1, 1, 1).lerp(Color(1.15, 1.08, 0.9), rng.randf() * 0.5) * (0.8 + 0.3 * rng.randf())
			_cand.append([p, DrawnGround.at_bare(p).x, kind, size, col, rng.randf() * TAU, 0.8 + 0.4 * rng.randf(), rng.randi() % 3, rng.randf()])
			_stand(p, "plants", 0.6)
	return true


## B1: bushes on the hillsides round this middle, in loose patches, thicker where steeper, never on rock.
func _bushes(mid: Vector2, W: Dictionary) -> bool:
	var B: Dictionary = Look.cfg.b1
	var scale_n := float(B.web_scale) if OS.has_feature("web") else 1.0
	var step := 1.0 / sqrt(float(B.per_m2) * scale_n)
	var extent := float(B.extent)
	var fade := float(B.fade)
	var valley := PlotField.land == "valley" or PlotField.land == "island"
	var rng := _row_rng(W, 5151)
	var nx := int(2.0 * (extent + fade) / step)
	var shapes: int = _meshes.bush.size()
	var why: Dictionary = W.get_or_add("why", {"tries": 0, "fade": 0, "map": 0, "low": 0, "flat": 0, "steep": 0, "terrace": 0, "patch": 0, "kept": 0})
	for iz in range(W.row, nx):
		if iz > int(W.row) and field.pace.over():
			W.row = iz
			return false
		for ix in nx:
			var p := mid + Vector2((ix + rng.randf()) * step - extent - fade, (iz + rng.randf()) * step - extent - fade)
			var k := rng.randf()
			var k2 := rng.randf()
			var dm := p.distance_to(mid)
			why.tries += 1
			if dm > extent and k2 > 1.0 - (dm - extent) / fade:
				why.fade += 1
				continue
			if not PlotField.on_maps(p):
				why.map += 1
				continue
			var y := _height(p.x, p.y)
			if y < float(B.min_height):
				why.low += 1
				continue
			# (X3: how bushy the drift is here is asked before how steep the ground is: it is quicker, and most tries end here. The same bushes.)
			var patch := _noise_at(p.x * 0.022 + 0.31, p.y * 0.022 + 0.77) * 0.7 + _noise_at(p.x * 0.09 + 0.1, p.y * 0.09 + 0.4) * 0.3
			var drift := smoothstep(float(B.patch) - float(B.get("patch_edge", 0.12)), float(B.patch) + float(B.get("patch_edge", 0.12)), patch)
			if k > drift:
				why.patch += 1
				continue
			var gx := _height(p.x + 0.8, p.y) - _height(p.x - 0.8, p.y)
			var gz := _height(p.x, p.y + 0.8) - _height(p.x, p.y - 0.8)
			var sl := Vector2(gx, gz).length() / 1.6
			var steep := 1.0 - 1.0 / sqrt(1.0 + sl * sl)
			if steep < float(B.steep_from):
				why.flat += 1
				continue
			if steep > float(B.steep_to):
				why.steep += 1
				continue
			if valley and PlotField.valley_parts(p.x, p.y).y > 0.5:     # a worked terrace
				why.terrace += 1
				continue
			var want := drift * lerpf(0.35, 1.0, smoothstep(float(B.steep_from), float(B.steep_thick), steep))
			if k > want:
				why.patch += 1
				continue
			why.kept += 1
			var size: float = lerpf(B.size[0], B.size[1], rng.randf() * rng.randf())
			var col := Color(1, 1, 1).lerp(Color(1.1, 1.08, 0.86), rng.randf() * 0.6) * (0.75 + 0.35 * rng.randf())
			_cand.append([p, DrawnGround.at_bare(p).x, "bush", size, col, rng.randf() * TAU, 0.75 + 0.35 * rng.randf(), rng.randi() % shapes, rng.randf()])
			_stand(p, "bush", 0.8)
	if OS.get_cmdline_user_args().has("--timing"):
		print("Hill bushes round ", mid, ": ", why)
	return true


## D4: what a spot needs to know to stand on the ground as it is drawn (DrawnGround), the last of a candidate, only where the
## ground may give way beside the cliffs: its height (INF: not asked yet), how steep it may be, over how many metres, the lowest it may stand.
func _stand(p: Vector2, what: String, far: float) -> void:
	var how = beside(p, what, far)
	if how != null:
		(_cand.back() as Array).append(how)


func beside(p: Vector2, what: String, far: float) -> Variant:
	if not DrawnGround.near_cliff(p, far):
		return null
	return [INF, {"plants": float(cfg.plants.max_steep), "bush": float(Look.cfg.b1.steep_to), "stone": 0.2}[what], far, {"plants": float(cfg.plants.min_height), "bush": float(Look.cfg.b1.min_height), "stone": 1.6}[what]]


## Its height, or NAN where the ground has given way too steeply for it or lies under the rock. Where the town is not near the answer never changes:
## it is kept (at[0]; INF: not asked yet).
func _beside_cliff(p: Vector2, at: Array) -> float:
	if at.size() < 5:
		at.append(DrawnGround.block(p))
	var own := DrawnGround.gives and not DrawnGround.busy(at[4])
	if own and at[0] != INF:
		return at[0]
	var here := DrawnGround.at(p)
	var y := here.x
	if here.z > 0.0 and y < float(at[3]) or not DrawnGround.holds(p, here, at[1], at[2]):
		y = NAN
	if own:
		at[0] = y
	return y


## The rules' height, without remembering it for the next time: these spots are asked once.
static func _height(x: float, z: float) -> float:
	if not (PlotField.hill and (PlotField.land == "island" or PlotField.land == "valley")):
		return PlotField.height(x, z)
	var g := PlotField.bare_height(x, z)                     # (K7: without the player's terraces: _on_terrace says what those change)
	return g if Levelling.pads.is_empty() else Levelling.apply(x, z, g)


## L1: half-buried pale stones on the open hill, in loose drifts (data/hill_look.json stones). Shown with the new hillside only.
func _stones(mid: Vector2, W: Dictionary) -> bool:
	var S: Dictionary = HillGrass.cfg.stones
	var step := 1.0 / sqrt(float(S.per_m2))
	var extent := float(cfg.plants.extent) + float(cfg.plants.fade)
	var rng := _row_rng(W, 6161)
	var nx := int(2.0 * extent / step)
	for iz in range(W.row, nx):
		if iz > int(W.row) and field.pace.over():
			W.row = iz
			return false
		for ix in nx:
			var p := mid + Vector2((ix + rng.randf()) * step - extent, (iz + rng.randf()) * step - extent)
			var k := rng.randf()
			var big := rng.randf()
			var turn := rng.randf() * TAU
			var flat := rng.randf_range(0.7, 1.0)
			var shape := rng.randi() % 8
			var luck := rng.randf()
			if p.distance_to(mid) > extent or not PlotField.on_maps(p):
				continue
			var drift := _noise_at(p.x * 0.026 + 0.63, p.y * 0.026 + 0.17) * 0.65 + _noise_at(p.x * 0.11 + 0.2, p.y * 0.11 + 0.9) * 0.35
			if k > smoothstep(float(S.patch) - 0.16, float(S.patch) + 0.16, drift):
				continue
			var y := _height(p.x, p.y)
			if y < 1.6 or PlotField.valley_parts(p.x, p.y).y > 0.5:
				continue
			var gx := _height(p.x + 0.8, p.y) - _height(p.x - 0.8, p.y)
			var gz := _height(p.x, p.y + 0.8) - _height(p.x, p.y - 0.8)
			var sl := Vector2(gx, gz).length() / 1.6
			if 1.0 - 1.0 / sqrt(1.0 + sl * sl) > 0.2:
				continue
			_cand.append([p, DrawnGround.at_bare(p).x, "stone", lerpf(float(S.size[0]), float(S.size[1]), big * big * big), Color(1, 1, 1) * (0.85 + 0.3 * luck), turn, flat, shape, luck])
			_stand(p, "stone", 0.8)
	return true


## False: broken off (V3), the plants are still the old ones.
func _scatter() -> bool:
	var me := field.pace.begin("plants")
	_late = []                                                # K7
	var P: Dictionary = cfg.plants
	var plots := field.plots
	# each island's town has its own middle (J2): plants thin out with distance from it. With
	# one island (or the test grounds) there is one middle, as before.
	var sums := {}
	for line in plots.lines:
		for p in line.pts:
			var isle := PlotField.isle_at(p)
			if not sums.has(isle):
				sums[isle] = [Vector2.ZERO, 0]
			sums[isle][0] += p
			sums[isle][1] += 1
	if sums.is_empty():
		sums[0] = [Vector2.ZERO, 1]
	if PlotField.land != _cand_land:
		_cands = {}
	for isle in sums:
		var mid: Vector2 = ((sums[isle][0] as Vector2) / float(sums[isle][1])).snapped(Vector2(CHUNK, CHUNK))
		if not _cands.has(isle) or _cands[isle][0] != mid:
			var _fn := FreezeLog.now()
			if not await _candidates(mid, me):
				return false
			FreezeLog.fine("  where plants could stand", _fn)
			_cands[isle] = [mid, _cand, _strays(isle), [], 0]
		var _rocks := hash(TerraceWalls.boulders)               # (only when they really lie elsewhere: the walls are built anew far more often)
		if HillPlants.on() and ((_cands[isle][3] as Array).is_empty() or _cands[isle][4] != _rocks):      # X3: the real plants on those places, off the boulders
			var real = await HillPlants.places(_cands[isle][1], self, me)
			if real == null:
				return false
			_cands[isle][3] = real
			_cands[isle][4] = _rocks
	for isle in _cands.keys():
		if not sums.has(isle):
			_cands.erase(isle)
	# v1.274: an island whose ground is as it was keeps its plants
	var was := _isle_kept
	var now_kept := {}
	var ground := hash([Cliffs._works_key, DrawnGround.gives, Levelling.pads, field.dug, PlotField.maps_rect(), plots.half_w, P, StoneRun.on("hill"), HillPlants.on(), field.services.map(func(sv): return sv.at) if StoneRun.on("hill") else [], field.services.map(func(sv): return sv.get("land", []))])
	var n_all := 0
	for isle in sums:
		if field.pace.over() and await field.pace.gone("plants", me):
			_not_wanted(now_kept, was)
			return false
		var mine := []
		for line in plots.lines:
			if PlotField.isle_at(line.pts[0]) == isle:
				mine.append(line.pts)
		var key := hash([ground, _cands[isle][0], (_cands[isle][1] as Array).size(), _cands[isle][4], mine, _wear_round(_cands[isle][0]), _cands[isle][2].map(_wear_in)])
		if was.has(isle) and was[isle][0] == key and not field._f2_checking:
			now_kept[isle] = was[isle]
		else:
			var turn := Terraces.turn
			var made: Array = await _plant_isle(isle, me)
			if made.is_empty():                                # V3: not wanted any more
				_not_wanted(now_kept, was)
				return false
			now_kept[isle] = [key, made]
			_isle_turn[isle] = turn
		n_all += int(now_kept[isle][1][1])
	count = n_all
	_isle_kept = now_kept
	for isle in _isle_kept:
		if not was.has(isle) or not is_same(_isle_kept[isle], was[isle]):
			for mi in _isle_kept[isle][1][0]:
				_holder.add_child(mi)
	for isle in was:
		if not _isle_kept.has(isle) or not is_same(_isle_kept[isle], was[isle]):
			for mi in was[isle][1][0]:
				mi.visible = false                                # (V3: the new ones stand already)
				mi.queue_free()
	var late: Array = _late if _late != null else []          # K7: walls that came or went while this was being done
	_late = null
	for r in late:
		on_new_ground(r, null, Terraces.turn)
	return true


# ---------------------------------------------------------------- K7: the terraces the player builds
var _isle_turn := {}                     # island -> Terraces.turn when its plants were set
var _late = null                         # while plants are being set (_scatter): the ground that has changed meanwhile; else null

## The ground inside `r` has another height now (the sea's metres): the plants whose pieces of ground it touches are set again, and only those.
## (`pace`: scripts/terrace_view.gd's own, a little in each picture. The old ones stand until the new ones are ready.)
## `turn`: Terraces.turn when it changed; plants set later than that are right already.
func on_new_ground(r: Rect2, pace, turn: int) -> void:
	if not on:
		return
	if _late != null:
		_late.append(r)
	for isle in _isle_kept.keys():
		if not _cands.has(isle):
			continue
		if _isle_turn.get(isle, 0) >= turn:
			continue
		var kept: Array = _isle_kept[isle][1]
		if not (kept[3] as Array).any(func(key: Array) -> bool: return _piece_of(key).intersects(r)) and not r.grow(200.0).has_point(_cands[isle][0]):
			continue
		var made: Array = await _plant_isle(isle, pace.begin("plants") if pace != null else 0, r, pace)
		if made.is_empty():
			return
		if not _isle_kept.has(isle) or not is_same(_isle_kept[isle][1], kept):      # all plants were set anew meanwhile, on the new ground
			for mi in made[0]:
				mi.free()
			continue
		for i in range(kept[0].size() - 1, -1, -1):
			if not _piece_of(kept[3][i]).intersects(r):
				continue
			var mi: Node3D = kept[0][i]
			mi.visible = false
			mi.queue_free()
			for part in [0, 2, 3]:
				(kept[part] as Array).remove_at(i)
		for mi in made[0]:
			_holder.add_child(mi)
		for part in [0, 2, 3]:
			(kept[part] as Array).append_array(made[part])
		kept[1] = 0
		for mi in kept[0]:
			kept[1] += (mi as MultiMeshInstance3D).multimesh.instance_count


## The piece of ground that plants of a kind are drawn with: `key` as in _plant_isle.
func _piece_of(key: Array) -> Rect2:
	var K := HillPlants.kind(key[2]) if HillPlants.on() else {}
	var side: float = CHUNK if K.is_empty() else float(K.patch_m)
	return Rect2(key[0] * side, key[1] * side, side, side)


## A plant `wide` metres round on or beside one of the player's terraces: INF = no terrace is near, NAN = it cannot stand there, else its height.
## On a flat with a crop the few weeds of today's terraces; on a bare one more of them, and no bushes, no stones; nothing in or right under a wall.
func _on_terrace(p: Vector2, small: bool, wide: float, luck: float) -> float:
	var L: Dictionary = Terraces.cfg.look
	var t := Terraces.spot(p)
	for o: Vector2 in [Vector2(wide, 0), Vector2(-wide, 0), Vector2(0, wide), Vector2(0, -wide)]:
		if Terraces.spot(p + o).y > float(L.plants_steep):
			return NAN
	if Terraces.on_works(p):                                   # N17: the ground of one that is being built is cleared first
		return NAN
	if t.x <= 0.0:
		return INF
	if t.y > float(L.plants_steep) or terraces_rock.is_valid() and terraces_rock.call(p, wide):
		return NAN
	if t.x > 0.5 and (not small or luck > (float(cfg.plants.on_terraces) if t.z > 0.5 else float(L.weeds))):
		return NAN
	return DrawnGround.at(p).x

var terraces_rock := Callable()          # (spot, how wide) -> is it inside a boulder at the end of one of his walls? (scripts/terrace_view.gd)


## V3: plants made for a town that has changed again meanwhile.
func _not_wanted(now_kept: Dictionary, was: Dictionary) -> void:
	for isle in now_kept:
		if not was.has(isle) or not is_same(now_kept[isle], was[isle]):
			for mi in now_kept[isle][1][0]:
				mi.free()


var _isle_kept := {}             # island -> [what its plants were drawn from, [its nodes, how many plants]]


## The trodden ground an island's plants read, as one number.
func _wear_round(mid: Vector2) -> int:
	var P: Dictionary = cfg.plants
	var far := maxf(float(P.extent) + float(P.fade), float(Look.cfg.b1.extent) + float(Look.cfg.b1.fade)) + 4.0          # (D4: and what makes the ground stand again under the outermost)
	var m := PlotField.map_spot(mid)
	if is_inf(m.x):
		return hash(_wear)
	return _wear_in(Rect2(m - Vector2(far, far), Vector2(far, far) * 2.0))


## V3 (25 Dec 2026): the plants round a town reach over on to its neighbour island: where they stand there (squares of the maps), one for each
## island. A lane trodden there used to leave a bush of the first town standing in it.
func _strays(isle: int) -> Array:
	var by := {}
	for c in _cand:
		var k := PlotField.isle_at(c[0])
		if k != isle:
			var m := PlotField.map_spot(c[0])
			if not is_inf(m.x):
				by[k] = (by[k] as Rect2).expand(m) if by.has(k) else Rect2(m, Vector2.ZERO)
	return by.values().map(func(r: Rect2) -> Rect2: return r.grow(4.0))


## The trodden ground in a rectangle of the maps, as one number.
func _wear_in(r: Rect2) -> int:
	var x0 := clampi(int((r.position.x - _lo.x) / _cell), 0, _cells)
	var x1 := clampi(int((r.end.x - _lo.x) / _cell) + 1, 0, _cells)
	var out := PackedInt32Array()
	var used := GroundUse.on() and use.map.size() == _wear.size()      # LOOK2
	for iz in range(clampi(int((r.position.y - _lo.y) / _cell), 0, _cells_z), clampi(int((r.end.y - _lo.y) / _cell) + 1, 0, _cells_z)):
		out.append(hash(_wear.slice(iz * _cells + x0, iz * _cells + x1)))
		if used:
			out.append(hash(use.map.slice(iz * _cells + x0, iz * _cells + x1)))
	return hash(out)


## Its nodes (not yet in the picture), how many plants, and where the plants of each node stand. Empty: broken off (V3).
func _plant_isle(isle: int, me: int, only := Rect2(), own_pace = null) -> Array:      # (`only`: K7, only the pieces of ground this touches)
	var pace: RefCounted = own_pace if own_pace != null else field.pace
	var P: Dictionary = cfg.plants
	var plots := field.plots
	var nodes := []
	var spots := []                                           # V3: where the plants of each node stand (give_way)
	var pieces := []                                          # K7: and which piece of ground each is (as in groups)
	var n := 0
	var groups := {}                                          # [chunk x, chunk z, kind, shape] -> [Transform3D, Color, spot, ...]
	var hill_new := StoneRun.on("hill")
	var real := HillPlants.on()                               # X3
	if real:
		_know_built()
	var some := only.has_area()
	var about := only.grow(maxf(CHUNK, HillPlants.widest() if real else 0.0))
	var walls := Terraces.some
	var placed := PackedVector2Array(field.services.map(func(sv): return sv.at))
	var clear := float(HillGrass.cfg.stones.clear_m)
	var pens := Goats.list.map(func(s): return [_box(s.own_plot.poly), PackedVector2Array(s.own_plot.poly)])      # GOAT1: goats leave no bush, and none stands in one
	for list in [_cands[isle][3 if real else 1]]:
		for cnd in list:
			if pace.over() and await pace.gone("plants", me):
				return []
			var p: Vector2 = cnd[0]
			if some and (not about.has_point(p) or not _piece_of(cnd[12] if cnd.size() > 10 else [floori(p.x / CHUNK), floori(p.y / CHUNK), cnd[2]]).intersects(only)):
				continue
			if cnd[2] == "stone" and not hill_new:
				continue
			if not pens.is_empty() and (cnd[11] if cnd.size() > 10 else cnd[3] * 0.5) > float(Goats.cfg.pen.eaten) and pens.any(func(P): return (P[0] as Rect2).has_point(p) and Geometry2D.is_point_in_polygon(p, P[1])):
				continue
			if cnd.size() > 10:                                   # X3
				_real_one(cnd, groups)
				continue
			var wear := wear_at(p)
			if wear > 0.12 + 0.5 * cnd[8]:
				continue
			if plots.lane_at(p) != 0 or field.cut_at(p):
				continue
			if cnd[2] == "stone":                                 # (last of all: it asks every building)
				var by := false
				for q in placed:
					if p.distance_squared_to(q) < clear * clear:
						by = true
						break
				if by:
					continue
			var y: float = cnd[1]
			if cnd.size() > 9:                                    # D4: beside the cliffs: where the ground is drawn now, if it can stand there
				y = _beside_cliff(p, cnd[9])
				if is_nan(y):
					continue
			if walls:                                             # K7
				var up := _on_terrace(p, cnd[2] in ["tuft", "weed"], cnd[3] * 0.5, cnd[8])
				if is_nan(up):
					continue
				if up != INF:
					y = up
			var size: float = cnd[3] * (1.0 - 0.45 * wear)
			var basis := Basis(Vector3.UP, cnd[5]).scaled(Vector3(size, size * cnd[6], size))
			var key := [int(floor(p.x / CHUNK)), int(floor(p.y / CHUNK)), cnd[2], cnd[7]]
			var down := 0.02
			if cnd[2] == "stone":                                 # L1: as wide as asked, its foot in the ground
				var bb: AABB = (_meshes.stone[cnd[7]] as Mesh).get_aabb()
				size = cnd[3] / maxf(bb.size.x, bb.size.z)
				basis = Basis(Vector3.UP, cnd[5]).scaled(Vector3(size, size * cnd[6], size))
				down = (bb.position.y + bb.size.y * float(HillGrass.cfg.stones.sunk)) * size * cnd[6]
			if not groups.has(key):
				groups[key] = []
			groups[key].append(Transform3D(basis, Vector3(p.x, y - down, p.y) - Vector3((key[0] + 0.5) * CHUNK, 0, (key[1] + 0.5) * CHUNK)))
			groups[key].append(cnd[4])
			groups[key].append(p)
	var range_end := float(P.range_web) if OS.has_feature("web") else float(P.range_pc)
	for key in groups:
		if pace.over() and await pace.gone("plants", me):
			for mi in nodes:
				mi.free()
			return []
		var arr: Array = groups[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var kind := str(key[2]) + ("_new" if hill_new and _meshes.has(str(key[2]) + "_new") else "")
		mm.mesh = _meshes[kind][key[3] % (_meshes[kind] as Array).size()]
		mm.instance_count = arr.size() / 3
		var at := PackedVector2Array()
		at.resize(mm.instance_count)
		for i in mm.instance_count:
			mm.set_instance_transform(i, arr[i * 3])
			mm.set_instance_color(i, arr[i * 3 + 1])
			at[i] = arr[i * 3 + 2]
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = _mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3((key[0] + 0.5) * CHUNK, 0, (key[1] + 0.5) * CHUNK)     # the far cut-off is measured from here
		var to := range_end * (1.6 if key[2] == "scrub" else 1.0)
		if key[2] == "bush":                                  # B1: drawn further, they are what makes the hills green
			to = float(Look.cfg.b1.range_web) if OS.has_feature("web") else float(Look.cfg.b1.range_pc)
		if key[2] == "stone":
			mi.material_override = _stone_mat
			to = float(HillGrass.cfg.stones.range_m)
		var K := HillPlants.kind(key[2]) if real else {}          # X3
		if not K.is_empty():
			mi.material_override = HillPlants.material()
			mi.position = Vector3((key[0] + 0.5) * float(K.patch_m), 0, (key[1] + 0.5) * float(K.patch_m))
			to = float(K.range_m)
			if bool(K.shadow):
				_casters.append([mi, mi.position + Vector3(0, (arr[0] as Transform3D).origin.y, 0)])
				_eye = Vector3.INF
		Quality.reach(mi, &"plants", to)                      # GS1
		mi.visibility_range_end_margin = 12.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		nodes.append(mi)
		spots.append(at)
		pieces.append(key)
		n += mm.instance_count
	return [nodes, n, spots, pieces]


## X3: one of the real plants (HillPlants.places), if it can stand there now: nothing built or trodden where it grows or where its leaves reach; else
## a smaller one, else none. Where the town is not near there is nothing to ask.
func _real_one(cnd: Array, groups: Dictionary) -> void:
	var p: Vector2 = cnd[0]
	var size: float = cnd[3]
	if DrawnGround.busy(cnd[10]):
		var m := PlotField.map_spot(p) - _lo
		var i := int(m.y / _cell) * _cells + int(m.x / _cell)  # (every place was found on the map, so it is on it)
		if _built[i] & (3 if cnd[1] < 4.5 else 1):            # (what stands in the sea or beside it reaches no further up)
			return
		if _wear[i] > 0:                                      # else no lane, house or yard is near
			var wear := _wear[i] / 255.0
			var S: Dictionary = HillPlants.C().stand
			if wear > lerpf(S.trodden_mid[0], S.trodden_mid[1], cnd[8]):
				return
			var less := 1.0 - float(S.shrink) * wear
			var foot: float = cnd[11] * less
			size *= less
			if not _room(p, foot, float(S.trodden)):
				size *= float(S.small)
				if not _room(p, foot * float(S.small), float(S.trodden)):
					return
	var groups_of: Dictionary = {}                            # LOOK2: in groups, where the ground is green
	if GroundUse.on() and use.at(p) > 0.02:
		groups_of = use.C.groups
		if use.bare_at(p) > lerpf(groups_of.bare[0], groups_of.bare[1], cnd[8]):
			return
	var y: float = cnd[1]
	if cnd[9] != null:
		y = _beside_cliff(p, cnd[9])
		if is_nan(y):
			return
	var stands: Basis = cnd[5]
	if Terraces.some:                                         # K7
		var K := HillPlants.kind(cnd[2])
		var up := _on_terrace(p, str(K.make) == "tuft", minf(float(cnd[11]), 0.8), cnd[8])
		if is_nan(up):
			return
		if up != INF:
			y = up
	var arr = groups.get(cnd[12])
	if arr == null:
		arr = []
		groups[cnd[12]] = arr
	(arr as Array).append(Transform3D(stands * size, Vector3(p.x, y - 0.02, p.y) - (cnd[13] as Vector3)))
	(arr as Array).append(cnd[4])
	(arr as Array).append(p)
	if not groups_of.is_empty() and cnd[9] == null and str(HillPlants.kind(cnd[2]).make) != "agave":
		_with_others(cnd, size, groups_of, arr)


## LOOK2: smaller ones of its kind beside a plant in the town, where it is green and there is room: a group and not a dot. The same ones each time.
func _with_others(cnd: Array, size: float, G: Dictionary, arr: Array) -> void:
	var p: Vector2 = cnd[0]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([p, 62])
	if rng.randf() > float(G.company):
		return
	var turn := rng.randf() * TAU
	for i in rng.randi_range(int(G.how_many[0]), int(G.how_many[1])):
		turn += rng.randf_range(0.9, 2.4)
		var less := rng.randf_range(float(G.size[0]), float(G.size[1]))
		var q := p + Vector2.from_angle(turn) * (rng.randf_range(float(G.away[0]), float(G.away[1])) + float(cnd[11]) * 0.6)
		var m := PlotField.map_spot(q)
		if is_inf(m.x):
			continue
		m -= _lo
		var k := int(m.y / _cell) * _cells + int(m.x / _cell)
		if k < 0 or k >= _built.size() or _built[k] != 0 or use.bare_at(q) > float(G.bare[0]) or not suits(q) or not _room(q, float(cnd[11]) * less * 0.7, 0.5):
			continue
		if Terraces.some and _on_terrace(q, true, 0.6, 0.0) != INF:      # (none in or beside a wall of his)
			continue
		var on_it := DrawnGround.at(q)
		if on_it.x < float(cfg.plants.min_height) or DrawnGround.near_cliff(q, 1.0):
			continue
		arr.append(Transform3D((cnd[5] as Basis) * Basis(Vector3.UP, turn) * size * less, Vector3(q.x, on_it.x - 0.02, q.y) - (cnd[13] as Vector3)))
		arr.append(cnd[4])
		arr.append(q)


## Is there room for a plant this wide: no lane, house or yard under it?
func _room(p: Vector2, r: float, trodden: float) -> bool:
	for o: Vector2 in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
		if wear_at(p + o) > trodden or field.plots.lane_at(p + o) != 0 or field.cut_at(p + o):
			return false
	return true


## X3: where something is built, or within a metre or so (Cliffs.keep_clear knows: mills, kilns, store houses, 1; piers, ramps, quays, 2): on the
## squares of the wear map, looked up once for every plant.
var _built := PackedByteArray()
var _built_key := 0
func _know_built() -> void:
	var r := PlotField.maps_rect()
	var key := hash([Cliffs._works_key, Cliffs._works.size(), r, _cells, _cells_z])
	if key == _built_key and _built.size() == _wear.size():
		return
	_built_key = key
	_built = PackedByteArray()
	_built.resize(_wear.size())
	var wide := int(r.size.x)
	var i := Cliffs._works.find(255)
	while i >= 0:
		var x := int((i / 2 % wide + 0.5) / _cell)
		var z := int((i / 2 / wide + 0.5) / _cell)
		for dz in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				if x + dx >= 0 and z + dz >= 0 and x + dx < _cells and z + dz < _cells_z:
					_built[(z + dz) * _cells + x + dx] |= 2 - 1 * (i % 2)
		i = Cliffs._works.find(255, i + 1)


## X3: is this ground for a plant at all (the island's own, before any town)? As for the bushes: not the shore, not a worked terrace, not rock.
func suits(p: Vector2) -> bool:
	if not PlotField.on_maps(p) or _height(p.x, p.y) < float(Look.cfg.b1.min_height) or PlotField.valley_parts(p.x, p.y).y > 0.5:
		return false
	return DrawnGround.steep(Vector2(_height(p.x + 0.8, p.y) - _height(p.x - 0.8, p.y), _height(p.x, p.y + 0.8) - _height(p.x, p.y - 0.8)).length() / 1.6) <= float(Look.cfg.b1.steep_to)


## X3: only the plants near the camera cast a shadow (data/hill_plants.json far.shadow_m): looked at again when it has moved a few metres.
var _casters := []                       # [their node, its place]
var _eye := Vector3.INF
func _process(_dt: float) -> void:
	if _casters.is_empty():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_squared_to(_eye) < 16.0:
		return
	_eye = cam.global_position
	var far := float(HillPlants.C().far.shadow_m)
	var left := []
	for c in _casters:
		if not is_instance_valid(c[0]) or (c[0] as Node).is_queued_for_deletion():
			continue
		left.append(c)
		var want := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (c[1] as Vector3).distance_to(_eye) < far else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if (c[0] as GeometryInstance3D).cast_shadow != want:
			(c[0] as GeometryInstance3D).cast_shadow = want
	_casters = left


# ---------------------------------------------------------------- the three shapes, built here

## A tuft: thin leaves leaning out from one point. UV.y is the height along the leaf (for the
## wind); normals lean upwards so the tuft is lit softly, like the ground it stands on.
func _blades(rng: RandomNumberGenerator, n: int, height: float, width: float, lean: float, base: Color, tip: Color) -> ArrayMesh:
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	for i in n:
		var a := TAU * (i + rng.randf() * 0.8) / n
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x)
		var h := height * (0.55 + 0.6 * rng.randf())
		var l := lean * (0.4 + 0.8 * rng.randf())
		var w := width * (0.7 + 0.6 * rng.randf())
		var root := out * 0.03 * rng.randf()
		var mid := root + out * l * h * 0.35 + Vector3.UP * h * 0.6
		var top := root + out * l * h * 0.95 + Vector3.UP * h * (1.0 - 0.25 * l)
		var shade := 0.85 + 0.3 * rng.randf()
		var nn := (Vector3.UP * 1.6 + out * 0.6).normalized()
		var cb := base * shade
		var cm := base.lerp(tip, 0.6) * shade
		var ct := tip * shade
		for tri in [[root - side * w, root + side * w, mid + side * w * 0.7, cb, cb, cm, 0.0, 0.0, 0.6],
				[root - side * w, mid + side * w * 0.7, mid - side * w * 0.7, cb, cm, cm, 0.0, 0.6, 0.6],
				[mid - side * w * 0.7, mid + side * w * 0.7, top, cm, cm, ct, 0.6, 0.6, 1.0]]:
			for k in 3:
				v.append(tri[k])
				nr.append(nn)
				c.append(tri[3 + k])
				uv.append(Vector2(0.5, tri[6 + k]))
	return _mesh(v, nr, c, uv)


## Low scrub: a few squashed, lumpy domes run together. Dark underneath, lighter on top.
## B1: a low Mediterranean shrub: five to seven flattened lumps of different sizes run together, darker inside.
func _shrub(rng: RandomNumberGenerator) -> ArrayMesh:
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var rings := 2
	var segs := 6
	var lobes := rng.randi_range(5, 7)
	var tint: Color = [Color(0.17, 0.21, 0.10), Color(0.20, 0.22, 0.11), Color(0.15, 0.19, 0.11), Color(0.19, 0.20, 0.12)][rng.randi() % 4]
	for lobe in lobes:
		var a := rng.randf() * TAU
		var off := 0.0 if lobe == 0 else rng.randf_range(0.18, 0.42)
		var ctr := Vector3(cos(a) * off, rng.randf_range(-0.04, 0.06), sin(a) * off)
		var rad := 0.42 * (1.0 if lobe == 0 else rng.randf_range(0.45, 0.8))
		var ht := rad * rng.randf_range(0.6, 0.95) * (1.0 - off * 0.5)
		var grid := []
		for r in rings + 1:
			var row := []
			var phi := (PI * 0.5) * float(r) / rings
			for sg in segs:
				var th := TAU * float(sg) / segs + (0.35 if r % 2 == 1 else 0.0) + lobe
				var bump := 1.0 + rng.randf_range(-0.22, 0.22) if r < rings else 1.0
				var dir := Vector3(cos(th) * cos(phi), sin(phi), sin(th) * cos(phi))
				row.append([ctr + Vector3(dir.x * rad * bump, maxf(dir.y * ht * bump, 0.0), dir.z * rad * bump) - Vector3(0, 0.04 if r == 0 else 0.0, 0), dir])
			grid.append(row)
		var leaf: Color = tint * rng.randf_range(0.8, 1.2)
		for r in rings:
			for sg in segs:
				var s1 := (sg + 1) % segs
				for tri in [[grid[r][sg], grid[r + 1][sg], grid[r][s1]], [grid[r][s1], grid[r + 1][sg], grid[r + 1][s1]]]:
					var fleck := rng.randf_range(0.75, 1.3)
					for k in 3:
						var p: Vector3 = tri[k][0]
						var d: Vector3 = tri[k][1]
						v.append(p)
						nr.append((d + Vector3.UP * 0.5).normalized())
						var up := clampf(p.y / 0.4, 0.0, 1.0)
						c.append(leaf * lerpf(0.6, 1.25, up) * fleck)
						uv.append(Vector2(0.5, up * 0.2))
	return _mesh(v, nr, c, uv)


## L1: a low shrub of the dry hills (lentisk, cistus, wild lavender): narrow grey-green leaves standing out of a small dark middle.
func _spiky(rng: RandomNumberGenerator, which: int) -> ArrayMesh:
	var S: Dictionary = HillGrass.cfg.shrubs
	var CC: Array = S.colours[which % (S.colours as Array).size()]
	var leaf := Color(CC[0], CC[1], CC[2])
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var hearts := [Vector3.ZERO]
	for i in rng.randi_range(2, 3):
		var a := rng.randf() * TAU
		hearts.append(Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.18, 0.34))
	for h: Vector3 in hearts:                                 # the dark middles, so nothing is seen through
		var r := 0.20 if h == Vector3.ZERO else 0.15
		for s in 6:
			var a0 := TAU * s / 6.0
			var a1 := TAU * (s + 1) / 6.0
			for e in [h + Vector3(cos(a0) * r, -0.04, sin(a0) * r), h + Vector3(cos(a1) * r, -0.04, sin(a1) * r), h + Vector3(0, r * 1.1, 0)]:
				v.append(e)
				nr.append(((e - h) + Vector3.UP * 0.4).normalized())
				c.append(leaf * 0.38)
				uv.append(Vector2(0.5, 0.0))
	for i in int(S.spikes):
		var h: Vector3 = hearts[i % hearts.size()]
		var a := rng.randf() * TAU
		var phi := asin(rng.randf_range(0.08, 1.0))
		var dir := Vector3(cos(a) * cos(phi), sin(phi), sin(a) * cos(phi))
		var side := dir.cross(Vector3.UP).normalized().rotated(dir, rng.randf_range(-0.9, 0.9)) * float(S.wide)
		var ln := rng.randf_range(float(S.long[0]), float(S.long[1])) * (1.0 if h == Vector3.ZERO else 0.8)
		var root := h + dir * 0.10
		var top := root + dir * ln + Vector3(0, -0.04, 0)
		var shade := rng.randf_range(0.75, 1.3) * lerpf(0.75, 1.15, dir.y)
		var mid := root.lerp(top, 0.45)
		var nn := (dir + Vector3.UP * 0.5).normalized()
		for tri in [[root, mid - side, mid + side], [mid + side, mid - side, top]]:
			for e: Vector3 in tri:
				v.append(e)
				nr.append(nn)
				var f := clampf((e - root).length() / ln, 0.0, 1.0)
				c.append(leaf * shade * lerpf(0.5, 1.25, f))
				uv.append(Vector2(0.5, f * dir.y * 0.4))
	return _mesh(v, nr, c, uv)


func _dome(rng: RandomNumberGenerator, lobes: int) -> ArrayMesh:
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var rings := 4
	var segs := 8
	for lobe in lobes:
		var ctr := Vector3(rng.randf_range(-0.28, 0.28), 0, rng.randf_range(-0.28, 0.28)) if lobe > 0 else Vector3.ZERO
		var rad := 0.5 * (1.0 if lobe == 0 else rng.randf_range(0.55, 0.8))
		var ht := rad * rng.randf_range(0.75, 1.05)
		var grid := []
		for r in rings + 1:
			var row := []
			var phi := (PI * 0.5) * float(r) / rings                # 0 = rim, PI/2 = top
			for s in segs:
				var th := TAU * float(s) / segs + (0.3 if r % 2 == 1 else 0.0)
				var bump := 1.0 + rng.randf_range(-0.16, 0.16) if r < rings else 1.0
				var dir := Vector3(cos(th) * cos(phi), sin(phi), sin(th) * cos(phi))
				row.append([ctr + Vector3(dir.x * rad * bump, dir.y * ht * bump, dir.z * rad * bump), dir])
			grid.append(row)
		var leaf := Color(0.135, 0.175, 0.095) * rng.randf_range(0.85, 1.15)
		for r in rings:
			for s in segs:
				var s1 := (s + 1) % segs
				for tri in [[grid[r][s], grid[r + 1][s], grid[r][s1]], [grid[r][s1], grid[r + 1][s], grid[r + 1][s1]]]:
					var fleck := rng.randf_range(0.82, 1.22)
					for k in 3:
						var p: Vector3 = tri[k][0]
						var d: Vector3 = tri[k][1]
						v.append(p)
						nr.append((d + Vector3.UP * 0.7).normalized())
						var up := clampf(p.y / ht, 0.0, 1.0)
						c.append(leaf * lerpf(0.5, 1.25, up) * fleck)
						uv.append(Vector2(0.5, up * 0.35))
	return _mesh(v, nr, c, uv)


func _mesh(v: PackedVector3Array, nr: PackedVector3Array, c: PackedColorArray, uv: PackedVector2Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = nr
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_TEX_UV] = uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
