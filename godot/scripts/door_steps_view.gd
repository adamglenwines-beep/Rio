class_name DoorStepsView
extends RefCounted
## X1 and X2 (25 Dec 2026): draws the ways up to house doors that scripts/door_steps.gd works out: thresholds, the plain flights of kit pieces,
## the stairs with an iron rail and the low steps that face the lane. PlotField._draw_steps calls it. Everything alike is one batch: all worn
## slabs together, all bars of all rails together, and the solid sides of the stairs one batch for each stone, as the plain stairs have it (D7).
## It also tells who walks how to get from the lane to a door (`ways`) and how high the steps are (`height`).

var f                                      # the PlotField
var list := []                             # every door with a way up: [[door, way up], ...]
var ways := {}                             # the middle of a house's front -> the way from its door to the lane
var _at := {}                              # 4 m squares -> places in `list`

static var keep := false                   # for checks without a window: remember every piece drawn in `drawn`: [mesh, place, what, whose: a place in `list`]
var drawn := []
var old_pieces := []                       # the same of the old way (_draw_steps itself)

static var _side: ArrayMesh = null
static var _bar: ArrayMesh = null
static var _iron: ShaderMaterial = null


# ---------------------------------------------------------------- the doors and what stands about them

## Every door of every house that stands, as DoorSteps wants it.
func doors() -> Array:
	var out := []
	var gh: float = Kit.dim("ground_h")
	var uh: float = Kit.dim("upper_h")
	for h in f.plots.houses:
		if not f.house_nodes.has(h.key) or not (f.house_nodes[h.key] as Node).has_meta("info"):
			continue
		var info: Dictionary = f.house_nodes[h.key].get_meta("info")
		for i in mini((info.walls as Array).size(), (h.local as Array).size()):
			var w := {}
			for bay in info.walls[i].bays:
				var upf: int = bay.get("door_floor", 0)
				var wide: bool = str(bay.ground) in ["boat", "shop"] and upf == 0
				if not (bay.ground in ["door", "archdoor"]) and upf == 0 and not wide:
					continue
				if w.is_empty():
					w = f._wall(h, i)
				var at: Vector2 = (w.p as Vector2) + (w.dir as Vector2) * float(bay.u)
				if wide:                                        # KA6: the low step under a wide door, as high as its lower end wants it; never a flight, so nothing where it stands higher
					var half := half_of(bay)
					var hang := -INF
					for u: float in [-1.0, 0.0, 1.0]:
						hang = maxf(hang, float(h.floor_y) - float(f.door_ground(at + (w.dir as Vector2) * u * half + (w.out as Vector2) * float(DoorSteps.cfg.wide.before))))
					if hang >= float(DoorSteps.cfg.wide.step_from) and hang <= float(DoorSteps.cfg.low_up_to) + 0.03 and StoneRun.on("lowstep"):
						out.append({"at": at, "dir": w.dir, "out": w.out, "fy": float(h.floor_y), "drop": minf(hang, float(DoorSteps.cfg.low_up_to)), "upf": 0, "seed": int(h.seed),
							"key": hash([int(h.seed), i, int(bay.i)]), "u0": -float(bay.u), "u1": float(w.len) - float(bay.u), "half": half, "h": h, "wall": i, "bay": bay, "wide": true})
					continue
				var fy: float = float(h.floor_y) + (gh + uh * (upf - 1) if upf > 0 else 0.0)
				out.append({"at": at, "dir": w.dir, "out": w.out, "fy": fy, "drop": fy - float(f._pave_y(at + (w.out as Vector2) * (float(DoorSteps.T().depth) + 0.3))),
					"upf": upf, "seed": int(h.seed), "key": hash([int(h.seed), i, int(bay.i)]), "u0": -float(bay.u), "u1": float(w.len) - float(bay.u), "half": half_of(bay), "h": h, "wall": i, "bay": bay})
	return out


static func half_of(bay: Dictionary) -> float:
	var id := "%s_%d_ground" % [str(bay.ground), int(round(float(bay.nominal) * 1000.0))]
	return float((Kit.pieces.get(id, {}) as Dictionary).get("opening", {}).get("half_width", 0.5))


## What a way up near these doors must keep clear of, in 8 m squares: other doors, windows with their shutters, drainpipes, neighbours' walls.
## Only houses near one of the doors are looked at.
func things(near: Array) -> Dictionary:
	var out := {}
	var add := func(b: Dictionary) -> void:
		var c := Vector2i(floori((b.c as Vector2).x / 8.0), floori((b.c as Vector2).y / 8.0))
		if not out.has(c):
			out[c] = []
		out[c].append(b)
	var R: Dictionary = DoorSteps.cfg.room
	var gh: float = Kit.dim("ground_h")
	var pipe := Kit.mesh("drainpipe", "PipeGround")
	var kept := {}
	for h in f.plots.houses:
		var reach := float(R.near) + float(h.get("r", 6.0))
		if not near.any(func(D): return (D.at as Vector2).distance_squared_to(h.c) < reach * reach):
			continue
		var node: Node = f.house_nodes.get(h.key)
		var is_now := [node.get_instance_id() if node != null else 0, h.floor_y, h.low_y, h.m, h.c, h.faces.hash() if h.has("faces") else 0]
		if node != null and node.has_meta("info"):                  # (a drainpipe or a shutter may be hung later)
			for w in node.get_meta("info").walls:
				is_now.append((w.node as Node).get_child_count())
		kept[h.key] = _house_things[h.key] if _house_things.has(h.key) and _house_things[h.key][0] == is_now else [is_now, _of_house(h, node, R, gh, pipe)]
		for b in kept[h.key][1]:
			add.call(b)
	_house_things = kept
	return out


var _house_things := {}                    # a house -> [how it stood, what of it can be in the way]: worked out again only for a house that has changed

## What of one house can be in the way of steps.
func _of_house(h: Dictionary, node: Node, R: Dictionary, gh: float, pipe: Mesh) -> Array:
	var got := []
	var info := {}
	if node != null and node.has_meta("info"):
		info = node.get_meta("info")
	for i in (h.local as Array).size():
		var w: Dictionary = f._wall(h, i)
		if float(w.len) < 0.3:
			continue
		var o: Vector2 = w.out
		got.append(DoorSteps.box(((w.p as Vector2) + w.q) * 0.5 - o * 0.28, w.dir, float(w.len) * 0.5 - 0.1, 0.13, float(h.low_y) - 2.0, float(h.floor_y) + gh, "wall").merged({"of": h.key, "wall": i}))
		if info.is_empty() or i >= (info.walls as Array).size() or str(w.face) == "party":
			continue
		for bay in info.walls[i].bays:
			var at: Vector2 = (w.p as Vector2) + (w.dir as Vector2) * float(bay.u)
			var g := str(bay.ground)
			if g in ["door", "archdoor", "boat", "shop"]:
				got.append(DoorSteps.box(at + o * float(R.door_clear) * 0.5, w.dir, half_of(bay), float(R.door_clear) * 0.5, float(h.floor_y), float(h.floor_y) + float(R.door_high), "door").merged({"door": hash([int(h.seed), i, int(bay.i)])}))
			elif g == "window":
				got.append(DoorSteps.box(at + o * 0.1, w.dir, half_of(bay) * 2.0, 0.1, float(h.floor_y) + 0.95, float(h.floor_y) + 2.6, "window"))
		for n in (info.walls[i].node as Node).get_children():
			if n is MeshInstance3D and (n as MeshInstance3D).mesh == pipe:
				got.append(DoorSteps.box((w.p as Vector2) + (w.dir as Vector2) * (n as Node3D).position.x + o * 0.1, w.dir, 0.06, 0.1, float(h.floor_y) + 0.02, float(h.floor_y) + gh, "pipe"))
	return got


static func about(grid: Dictionary, at: Vector2) -> Array:
	var out := []
	var c := Vector2i(floori(at.x / 8.0), floori(at.y / 8.0))
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			out.append_array(grid.get(c + Vector2i(x, y), []))
	return out


## How far a spot is from the middle of the nearest lane.
func lane_away(p: Vector2) -> float:
	var ns: Array = f.plots.nearest_sample(p)
	if int(ns[0]) < 0:
		return 99.0
	var pts: PackedVector2Array = f.plots.lines[ns[0]].pts
	var i := int(ns[1])
	var d := float(ns[2])
	for k in [i - 1, i]:
		if k >= 0 and k + 1 < pts.size():
			d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, pts[k], pts[k + 1])))
	return d


## The id under which the plot of this house is stored once it is approved, or "" (its added pieces go by the house's own).
func _pid(h: Dictionary) -> String:
	var o: Dictionary = f.plots.houses[int(h.owner)] if str(h.get("kind", "")) == "annex" and h.has("owner") else h
	var id := str(o.get("pid", h.get("of_pid", "")))
	return id if Play.fixed.has(id) else ""


## Does another building stand right in front of this door (a piece added to the house, a neighbour built against it)? Then nobody can come to it
## and nobody can see it: it gets nothing at all.
func _walled_up(D: Dictionary) -> bool:
	var p: Vector2 = (D.at as Vector2) + (D.out as Vector2) * 0.4
	for h in f.plots.houses:
		if h.key != D.h.key and (h.c as Vector2).distance_squared_to(p) < pow(float(h.get("r", 8.0)) + 0.5, 2.0) and Geometry2D.is_point_in_polygon(p, PackedVector2Array(h.poly)):
			return true
	return false


## Every door with its way up: [[door, way up], ...]. A door of an approved house that has been given its way up keeps it (DoorSteps.kept); the others
## choose round those, the houses that were approved first before the later ones.
func plan() -> Array:
	DoorSteps.ready()
	var rails: bool = StoneRun.on("stairs")
	var lows: bool = StoneRun.on("lowstep")
	var all := doors()
	var up := []
	var out := []
	for D in all:
		if float(D.drop) <= -0.12:
			continue
		D["kind"] = DoorSteps.kind_of(int(D.seed), float(D.drop), int(D.upf), rails, lows)
		if str(D.kind) in ["level", "threshold"]:
			out.append([D, {"kind": D.kind, "bad": 0.0}])
		elif not _walled_up(D):
			up.append(D)
	if up.is_empty():
		return out
	var got := {}
	_steps_of = {}
	var free := []                                             # the doors that still have to choose
	for id in DoorSteps.kept.keys():
		if not Play.fixed.has(id):                                # (the plot is gone)
			DoorSteps.kept.erase(id)
	for D in up:
		D["pid"] = _pid(D.h) if StoneRun.on("lowstep" if D.kind == "low" else "stairs") else ""
		if D.pid != "":
			D["stood"] = DoorSteps.stood(D, f._pave_y, lane_away)
			var S := DoorSteps.again(D.pid, D, D.stood, f._pave_y, lane_away)
			if not S.is_empty():
				got[D.key] = S
				_put_down(D, S)
				continue
		free.append(D)
	var grid := things(free) if not free.is_empty() else {}
	var rank := {}
	for id in Play.fixed:
		rank[str(id)] = rank.size()
	for D in free:
		D["rank"] = int(rank.get(str(D.h.get("pid", "")), 1000000))
	free.sort_custom(func(a, b):
		if a.has("wide") != b.has("wide"):                        # (KA6: the steps of wide doors come last: they fit themselves in beside those of the house doors)
			return b.has("wide")
		if a.rank != b.rank:
			return a.rank < b.rank
		if a.at != b.at:
			return a.at < b.at
		return a.upf < b.upf)
	_grid = grid
	if not free.is_empty():
		_lanes = hash(f.plots.lines.map(func(l): return hash(l.pts)))
	for D in free:
		got[D.key] = _fit(D)
		_put_down(D, got[D.key])
	# two neighbours who do not both fit as they chose: the one that is in the way chooses again, after the other
	for round in 2:
		for D in free:
			if float(got[D.key].bad) <= 0.0:
				continue
			for E in free:
				if E.key == D.key or (E.at as Vector2).distance_squared_to(D.at) > 64.0:
					continue
				var was := [_steps_of[D.key], _steps_of[E.key]]
				_steps_of[D.key] = []
				_steps_of[E.key] = []
				var d := _fit(D)
				_put_down(D, d)
				var e := _fit(E)
				if float(d.bad) + float(e.bad) < float(got[D.key].bad) + float(got[E.key].bad) - 0.05:
					_put_down(E, e)
					got[D.key] = d
					got[E.key] = e
				else:
					_steps_of[D.key] = was[0]
					_steps_of[E.key] = was[1]
	for D in free:
		if D.pid != "":
			DoorSteps.keep(D.pid, D, D.stood, got[D.key])
	for D in up:
		out.append([D, got[D.key]])
	return out


var _grid := {}
var _wides := []                           # KA6: the wide doors with a low step: [door, way up]
var _steps_of := {}                        # a door's own number -> the blocks of its way up

func _put_down(D: Dictionary, S: Dictionary) -> void:
	_steps_of[D.key] = DoorSteps.blocks(D, S)
	for b in _steps_of[D.key]:
		b.what = "steps"


## KA6: does the low step of a wide door in the same wall come close to the middle of this door?
func steps_beside(D: Dictionary) -> bool:
	for e in _wides:
		if e[0].h.key == D.h.key and int(e[0].wall) == int(D.wall) and absf(float(e[0].bay.u) - float(D.bay.u)) - float(e[1].rows[-1].half) < float(DoorSteps.cfg.wide.pots_clear):
			return true
	return false


## One door's way up, given everything that stands about it and the ways up already chosen.
func _fit(D: Dictionary) -> Dictionary:
	if not StoneRun.on("lowstep" if D.kind == "low" else "stairs"):   # (with its switch off a flight goes where it always went)
		return DoorSteps.fit(D, D.kind, [], f._pave_y, func(_p: Vector2) -> float: return 99.0)
	var by := about(_grid, D.at).filter(func(t): return t.get("door", 0) != D.key and (t.what != "wall" or t.of != D.h.key or t.wall != D.wall))
	for k in _steps_of:
		if k != D.key and not (_steps_of[k] as Array).is_empty() and (_steps_of[k][0].c as Vector2).distance_squared_to(D.at) < 100.0:
			by.append_array(_steps_of[k])
	# as it was at the last redraw, when neither the door, nor the paving, nor the lanes, nor anything beside it has changed
	var sig := [D.at, D.out, D.fy, D.drop, D.kind, D.half, _lanes, hash(by)]
	for u: float in [-3.0, -1.5, 1.5, 3.0]:
		sig.append(f._pave_y((D.at as Vector2) + (D.dir as Vector2) * u + (D.out as Vector2)))
	if not _fits.has(D.key):
		_fits[D.key] = []
	for e in _fits[D.key]:
		if e[0] == sig:
			return e[1]
	var S := DoorSteps.fit(D, D.kind, by, f._pave_y, lane_away)
	(_fits[D.key] as Array).push_front([sig, S])
	if (_fits[D.key] as Array).size() > 6:                          # (a door in a tight spot is tried a few ways in one redraw)
		(_fits[D.key] as Array).pop_back()
	return S


var _fits := {}                            # a door -> [[how all stood, its way up], ...]
var _lanes := 0                            # a number for the lanes as they are

## As if everything had changed: a new game (NewGame.strip), and timing.
func forget() -> void:
	_fits = {}
	_house_things = {}
	_grid = {}
	_steps_of = {}
	_lanes = 0


# ---------------------------------------------------------------- drawing

func clear() -> void:
	list = []
	ways = {}
	_at = {}
	_prints = {}
	_blocks = {}
	drawn = []
	old_pieces = []


## All of it, as children of `parent`.
func draw(field, parent: Node3D) -> void:
	f = field
	var SP: Dictionary = Kit.pieces.get("steps", {})
	var many := {}                                                 # kit pieces, as _draw_steps gathers them: "steps/<node>/<stone>" -> places
	var customs := {}
	var slabs := [[], [], []]                                      # places, colours, numbers of their own
	var bars := []
	var sides := {}                                                # stone -> [places, the house's own numbers]
	var hung := {}
	var whose := {}
	var all := plan()
	_wides = all.filter(func(e): return e[0].has("wide") and str(e[1].kind) == "low")
	for pair in all:
		var D: Dictionary = pair[0]
		var S: Dictionary = pair[1]
		var h: Dictionary = D.h
		var out3 := Vector3(D.out.x, 0, D.out.y)
		var stone: String = f.look_stone(h)
		var of := ""
		var own := Color(0.5, float(h.floor_y), 1.0)
		if stone != "":
			var LH := Look.level1_house(int(h.get("seed", 0)))
			of = "/L1s-%s-%d" % [stone, LH.which]
			own = Color(LH.r, h.floor_y, LH.k)
		var put := func(node: String, at2: Vector2, top: float, thin := 1.0) -> void:
			var key := "steps/" + node + of
			if not many.has(key):
				many[key] = []
				customs[key] = []
			many[key].append(Transform3D(Basis(Vector3.UP.cross(out3), Vector3.UP, out3 * thin), Vector3(at2.x, top, at2.y)))
			customs[key].append(own)
		var wall: Node3D = f.house_nodes[h.key].get_meta("info").walls[D.wall].node
		if S.kind in ["level", "threshold"]:
			if S.kind == "level" and steps_beside(D):               # KA6: no pots where the step of the wide door beside it lies
				HousePlants.no_doorstep(wall, D.bay)
			elif S.kind == "level":                                # level with the lane: pots by the door (v1.45)
				HousePlants.doorstep(wall, D.bay, HousePlants.band(h.wealth, f.house_bare(h)), int(h.seed), f.pot_slots(h.m))
			put.call(SP.threshold, D.at, float(D.fy))
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = int(D.key)
		var tint := _tint(stone)
		if S.kind == "low":
			HousePlants.no_doorstep(wall, D.bay)                    # (Adam, 25 Dec: no pots on these steps)
			_low(slabs, rng, D, S, tint)
		else:
			HousePlants.no_doorstep(wall, D.bay)
			f._dbg.append("steps%d %.0f,%.1f,%.0f,%.0f drop %.2f %s" % [(S.parts as Array).size() - 1, D.at.x, D.fy, D.at.y, rad_to_deg(atan2(D.out.x, D.out.y)), D.drop, S.kind])
			_pots(parent, D, S)
			if S.kind == "plain":
				for k in (S.parts as Array).size():
					var p: Dictionary = S.parts[k]
					put.call(SP.landing if k == 0 else SP.steps[k % mini(int(DoorSteps.cfg.stairs.plain_shapes), (SP.steps as Array).size())], (D.at as Vector2) + (D.dir as Vector2) * float(p.u), float(p.y), float(S.deep) / 0.925)                 # (the kit's pieces stand out 92.5 cm)
			else:
				if not sides.has(of):
					sides[of] = [[], []]
				_stairs(slabs, sides[of], own, rng, D, S, tint)
				_rail(bars, D, S)
		list.append(pair)
		var c := Vector2i(floori(D.at.x / 4.0), floori(D.at.y / 4.0))
		if not _at.has(c):
			_at[c] = []
		_at[c].append(list.size() - 1)
		if D.has("wide"):                                        # (KA6: who comes to the house comes to its own door)
			pass
		elif not hung.has(h.m) or int(D.upf) < int(hung[h.m]):        # people come and go by the door on the lowest floor
			hung[h.m] = D.upf
			ways[h.m] = DoorSteps.way(D, S)
		if keep:
			var now := {"StepSlabs": slabs[0], "StairRails": bars}
			for key in many:
				now[key] = many[key]
			for key in sides:
				now["StairSides" + key] = sides[key][0]
			for key in now:
				if not whose.has(key):
					whose[key] = 0
				for i in range(whose[key], (now[key] as Array).size()):
					drawn.append([null, now[key][i], key, list.size() - 1])
				whose[key] = now[key].size()
	var km: Dictionary = f._kit_km()
	for key in customs.keys():
		if key.get_slice_count("/") < 3:
			customs.erase(key)
	for e in drawn:
		var k := str(e[2])
		e[0] = Kit.mesh("steps", k.get_slice("/", 1)) if k.begins_with("steps/") else {"StepSl": StoneWall.meshes()[0], "StairR": bar_mesh(), "StairS": side_mesh()}[k.left(6)]
	f._kit_batches(many, km, parent, customs)
	if not bool(DoorSteps.cfg.low.threshold_shadows):                # (what the graphics card saves here pays for the slabs)
		var flat := Kit.mesh("steps", SP.threshold)
		for n in parent.get_children():
			if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh.mesh == flat:
				(n as MultiMeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cellars()
	for of in sides:
		_batch(parent, "StairSides", side_mesh(), sides[of][0], [], sides[of][1], (f._stone_km(km, (of as String).trim_prefix("/")) if of != "" else km).Rubble)
	_batch(parent, "StepSlabs", StoneWall.meshes()[0], slabs[0], slabs[1], slabs[2], null)
	_batch(parent, "StairRails", bar_mesh(), bars, [], [], iron())


## A cellar door or a vent in the foot of a house that has come to lie behind its stairs is not shown.
func _cellars() -> void:
	var shapes := [Kit.mesh("base_door", "Door"), Kit.mesh("base_vent", "Vent")]
	for n in f.base_kit.get_children():
		if not (n is MeshInstance3D) or not (n as MeshInstance3D).mesh in shapes:
			continue
		var t: Transform3D = (n as Node3D).transform
		var c := Vector2(t.origin.x, t.origin.z)
		var o := Vector2(t.basis.z.x, t.basis.z.z).normalized()
		var bb: AABB = (n as MeshInstance3D).mesh.get_aabb()
		var me := DoorSteps.box(c + o * 0.1, o.orthogonal(), bb.size.x * 0.5, 0.15, t.origin.y + bb.position.y, t.origin.y + bb.end.y)
		(n as Node3D).visible = not list.any(func(pair): return (pair[0].at as Vector2).distance_squared_to(c) < 64.0 and (_steps_of[pair[0].key] as Array).any(func(b): return DoorSteps.into(b, me) > 0.0))


## The old way does not look at them: all are shown.
func _cellars_back(field) -> void:
	for n in field.base_kit.get_children():
		(n as Node3D).visible = true


func _batch(parent: Node3D, called: String, mesh: Mesh, places: Array, colours: Array, own: Array, mat: Material) -> void:
	if places.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colours.is_empty()
	mm.use_custom_data = not own.is_empty()
	mm.mesh = mesh
	mm.instance_count = places.size()
	for i in places.size():
		mm.set_instance_transform(i, places[i])
		if mm.use_colors:
			mm.set_instance_color(i, (colours[i] as Color).srgb_to_linear())       # (the stones' shader works in linear light)
		if mm.use_custom_data:
			mm.set_instance_custom_data(i, own[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = called
	mi.multimesh = mm
	if mat != null:
		mi.material_override = mat
	parent.add_child(mi)


## The colour of the worn slabs on an island of this stone.
func _tint(stone: String) -> Color:
	var C: Dictionary = DoorSteps.cfg.stone
	var t := Color(C.over[0], C.over[1], C.over[2])
	if stone != "":
		t = Look.level1_tint(stone, Origins.tint(stone, 1.0) * float(Lime.cfg.bare_shade))
	t = Color(float(C.slab[0]) * t.r / float(C.over[0]), float(C.slab[1]) * t.g / float(C.over[1]), float(C.slab[2]) * t.b / float(C.over[2]))
	var most := maxf(t.r, maxf(t.g, t.b))
	var by := minf(1.0, float(C.brightest) / most) if stone != "" else 1.0
	return Color(t.r * by, t.g * by, t.b * by)


## One worn slab: at = its middle, size along, up and out.
func _slab(slabs: Array, rng: RandomNumberGenerator, at: Vector3, along: Vector3, out: Vector3, size: Vector3, tint: Color) -> void:
	var C: Dictionary = DoorSteps.cfg.stone
	var yaw := deg_to_rad(rng.randf_range(-0.5, 0.5))
	var b := Basis(along.rotated(Vector3.UP, yaw) * size.x, Vector3.UP * size.y, out.rotated(Vector3.UP, yaw) * size.z)
	if b.determinant() < 0.0:
		b = Basis(-b.x, b.y, b.z)
	slabs[0].append(Transform3D(b, at))
	slabs[1].append((tint * rng.randf_range(float(C.vary[0]), float(C.vary[1]))).lerp(Color(tint.r, tint.r * 0.93, tint.r * 0.82), rng.randf() * float(C.warm)))
	slabs[2].append(Color(rng.randf(), rng.randf(), rng.randf(), 1.0))


## A straight row of slabs from a to b, their faces towards `out`, their tops at y.
func _row(slabs: Array, rng: RandomNumberGenerator, a: Vector2, b: Vector2, y: float, out: Vector2, tint: Color, depth: float, tall: float, lens: Array) -> void:
	var L := a.distance_to(b)
	if L < 0.05:
		return
	var d := (b - a) / L
	var s := 0.0
	while s < L - 0.01:
		var l := rng.randf_range(float(lens[0]), float(lens[1]))
		if s + l > L - float(lens[0]) * 0.6:
			l = L - s
		var c := a + d * (s + l * 0.5) - out * (depth * 0.5 - rng.randf_range(-0.012, 0.012))
		_slab(slabs, rng, Vector3(c.x, y - tall * 0.5 + rng.randf_range(-0.005, 0.005), c.y), Vector3(d.x, 0, d.y), Vector3(out.x, 0, out.y), Vector3(l - 0.008, tall, depth), tint)
		s += l


## X2: the low step: rows of slabs facing the lane, each going round both ends back to the wall.
func _low(slabs: Array, rng: RandomNumberGenerator, D: Dictionary, S: Dictionary, tint: Color) -> void:
	var L: Dictionary = DoorSteps.cfg.low
	var n: int = (S.rows as Array).size()
	for k in n:
		var r: Dictionary = S.rows[k]
		var y := float(D.fy) - float(r.y) + (0.012 if k == 0 else 0.0)
		var tall := maxf(y - float(S.foot), 0.14) if k == n - 1 else float(r.rise) + 0.12
		var front: Vector2 = (D.at as Vector2) + (D.out as Vector2) * float(r.front)
		var side: Vector2 = (D.dir as Vector2) * float(r.half)
		var deep := float(r.front) if k == 0 else float(r.front) - float(S.rows[k - 1].front) + 0.08
		_row(slabs, rng, front - side, front + side, y, D.out, tint, deep, tall, L.lens_top if k == 0 else L.lens)
		if k > 0:
			for sd: float in [-1.0, 1.0]:
				var s0: Vector2 = (D.at as Vector2) + side * sd
				_row(slabs, rng, s0 + (D.out as Vector2) * 0.02, s0 + (D.out as Vector2) * (float(r.front) - deep + 0.01), y, (D.dir as Vector2) * sd, tint, float(r.half) - float(S.rows[k - 1].half) + 0.09, tall, L.lens_side)


## X1: the worn slabs and the solid stone under them.
func _stairs(slabs: Array, side: Array, own: Color, rng: RandomNumberGenerator, D: Dictionary, S: Dictionary, tint: Color) -> void:
	var C: Dictionary = DoorSteps.cfg.stairs
	var deep := float(S.deep) - float(C.proud)
	var slab := float(C.slab)
	var o: Vector2 = D.out
	var o3 := Vector3(o.x, 0, o.y)
	var d3 := Vector3(D.dir.x, 0, D.dir.y)
	for k in (S.parts as Array).size():
		var q: Dictionary = S.parts[k]
		var p: Vector2 = (D.at as Vector2) + (D.dir as Vector2) * float(q.u)
		var top := float(q.y)
		var wide := float(q.wide)
		var low := minf(float(q.g), float(f._pave_y(p + o * (deep + 0.05)))) - float(C.into_ground)
		var y1 := top - slab * 0.75                                # the stonework underneath, from the wall to just behind the slabs' edge
		var c := p + o * (deep * 0.5)
		var x3 := Vector3.UP.cross(o3)
		side[0].append(Transform3D(Basis(x3 * wide, Vector3.UP * (y1 - low), o3 * (deep - 0.04)), Vector3(c.x, (y1 + low) * 0.5, c.y)))
		side[1].append(own)
		var nb := 2 if k == 0 or rng.randf() < float(C.two_slabs) else 1
		var split := 0.03 + (deep + 0.02) * rng.randf_range(0.4, 0.6)
		for j in nb:
			var z0 := 0.03 if j == 0 else split
			var z1 := deep + float(C.proud) if j == nb - 1 else split
			var lead := float(C.lead) if k > 0 else 0.0
			var m := p + (D.dir as Vector2) * (float(S.sgn) * lead * 0.5) + o * (z0 + z1) * 0.5
			_slab(slabs, rng, Vector3(m.x, top - slab * 0.5 + rng.randf_range(-0.004, 0.004), m.y), d3, o3, Vector3(wide + lead + (0.05 if k == 0 else 0.03), slab, z1 - z0 - 0.006), tint)


## X1: the iron rail on the open side and across the closed end of the landing.
func _rail(bars: Array, D: Dictionary, S: Dictionary) -> void:
	var R: Dictionary = DoorSteps.cfg.rail
	var d: Vector2 = (D.dir as Vector2) * float(S.sgn)
	var o: Vector2 = D.out
	var d3 := Vector3(d.x, 0, d.y)
	var up := Vector3.UP
	var top := up * float(R.top)
	var low := up * float(R.low)
	var deep := float(S.deep) - float(DoorSteps.cfg.stairs.proud) - float(R.in_from_edge)
	var z := o * deep
	var bar := func(a: Vector3, b: Vector3, thick: float) -> void:
		var way := b - a
		var long := way.length()
		way /= maxf(long, 0.001)
		var x := way.cross(up if absf(way.y) < 0.9 else d3).normalized()
		bars.append(Transform3D(Basis(x * thick, way.cross(x) * thick, way * long), (a + b) * 0.5))
	var half := float(S.parts[0].wide) * 0.5
	var line := []
	for q in [[-(half - 0.04), D.fy], [half - 0.02, D.fy]]:
		var p: Vector2 = (D.at as Vector2) + d * float(q[0]) + z
		line.append(Vector3(p.x, float(q[1]), p.y))
	if (S.parts as Array).size() > 1:
		var e: Dictionary = S.parts[-1]
		var p: Vector2 = (D.at as Vector2) + (D.dir as Vector2) * float(e.u) + d * float(e.wide) * 0.3 + z
		line.append(Vector3(p.x, float(e.y), p.y))
	for s in line.size() - 1:
		var a: Vector3 = line[s]
		var b: Vector3 = line[s + 1]
		bar.call(a + top, b + top, float(R.top_thick))
		bar.call(a + low, b + low, float(R.low_thick))
		var n := maxi(2, int(a.distance_to(b) / float(R.bar_every)))
		for j in n + 1:
			if j == 0 and s > 0:                                    # (the post at the corner of the landing is there already)
				continue
			var q := a.lerp(b, float(j) / n)
			bar.call(q - up * 0.05, q + top, float(R.post_thick) if j == 0 or j == n else float(R.bar_thick))
	var e0: Vector3 = line[0]
	var in3 := Vector3(o.x, 0, o.y) * (deep - float(R.end_from_wall))
	bar.call(e0 + top, e0 - in3 + top, float(R.top_thick))
	bar.call(e0 + low, e0 - in3 + low, float(R.low_thick))
	var m := maxi(2, int(in3.length() / float(R.bar_every)))
	for j in range(1, m + 1):
		var q := e0 - in3 * (float(j) / m)
		bar.call(q - up * 0.05, q + top, float(R.bar_thick))


## Pots up the steps, on the wall side (v1.46), as they always were.
func _pots(parent: Node3D, D: Dictionary, S: Dictionary) -> void:
	var n: int = (S.parts as Array).size() - 1
	if n < 3 or int(D.upf) > 0:
		return
	var h: Dictionary = D.h
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(h.seed), int(D.wall), int(D.bay.i), "steppots"])
	if rng.randf() >= float(HousePlants.cfg.step_pots[h.wealth]):
		return
	var variant: String = "Row3" if n < 5 else ("Row5" if rng.randf() < 0.5 else "Row5Mixed")
	if absf(float(S.parts[1].y) - float(S.parts[2].y) - float(DoorSteps.T().riser)) > 0.01:      # (the rows of pots are made for the usual riser)
		return
	var last: Dictionary = S.parts[-1]
	var down: Vector2 = (D.dir as Vector2) * float(S.sgn)
	var foot: Vector2 = (D.at as Vector2) + (D.dir as Vector2) * float(last.u) + down * (float(last.wide) * 0.5) + (D.out as Vector2) * 0.2
	var cols := HousePlants.colours(int(h.seed))
	cols.merge(f.pot_slots(h.m), true)
	HousePlants._put(parent, "doorstep", "step_pots", variant, Vector3(foot.x, float(last.g), foot.y), cols, rad_to_deg(atan2(-down.x, -down.y)))


# ---------------------------------------------------------------- who walks on them

## The height of the steps at a spot, or -INF where there are none.
func height(p: Vector2) -> float:
	var best := -INF
	if list.is_empty():
		return best
	_lay_prints()
	if not _prints.has(Vector2i(floori(p.x / 2.0), floori(p.y / 2.0))):   # (nearly every spot of every way: no steps anywhere near)
		return best
	var c := Vector2i(floori(p.x / 4.0), floori(p.y / 4.0))
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			for i in _at.get(c + Vector2i(x, y), []):
				best = maxf(best, DoorSteps.height(list[i][0], list[i][1], p))
	return best


## Is there a step within `r` of this spot?
func on_steps(p: Vector2, r: float) -> bool:
	if not is_finite(height(p)):
		for o: Vector2 in [Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
			if is_finite(height(p + o)):
				return true
		return false
	return true


## The ground the steps cover, for those who walk past.
func outlines() -> Array:
	return list.map(func(pair):
		var F := DoorSteps.footprint(pair[0], pair[1])
		var a: Vector2 = (F.at as Vector2) + (F.dir as Vector2) * float(F.u0)
		var e: Vector2 = (F.at as Vector2) + (F.dir as Vector2) * float(F.u1)
		return PackedVector2Array([a, e, e + (F.out as Vector2) * float(F.z), a + (F.out as Vector2) * float(F.z)]))


var _prints := {}                          # 2 m squares -> the footprints of steps that somebody there must mind
var _blocks := {}                          # 8 m squares -> the outlines of the houses there

func _lay_prints() -> void:
	if _prints.is_empty():
		for pair in list:
			var F := DoorSteps.footprint(pair[0], pair[1])
			var c: Vector2 = (F.at as Vector2) + (F.dir as Vector2) * (float(F.u0) + float(F.u1)) * 0.5
			var r := (float(F.u1) - float(F.u0)) * 0.5 + float(F.z) + 1.0
			for x in range(floori((c.x - r) / 2.0), floori((c.x + r) / 2.0) + 1):
				for y in range(floori((c.y - r) / 2.0), floori((c.y + r) / 2.0) + 1):
					if not _prints.has(Vector2i(x, y)):
						_prints[Vector2i(x, y)] = []
					_prints[Vector2i(x, y)].append(F)


## Somebody's way through the lanes as it is walked: round the steps at the doors on the way, and, for somebody on foot, up and down the steps at the
## doors where it begins and ends. {} when it stays as it is.
func walked(path: PackedVector2Array, cum: PackedFloat32Array, half: float, foot: bool) -> Dictionary:
	var a := path[0]
	var e := path[path.size() - 1]
	var got := round_them(path, cum, half)
	if foot and (ways.has(a) or ways.has(e)):
		var b := DoorSteps.bend(got.get("path", path), got.get("cum", cum), ways, a, e)
		if not b.is_empty():                                       # (the first metres from his own steps may pass a neighbour's)
			got = b
			var own := [ways[a][0] if ways.has(a) else Vector2.INF, ways[e][0] if ways.has(e) else Vector2.INF]
			b = round_them(b.path, b.cum, half, own)
			if not b.is_empty():
				got = b
	return got


## A way led round the steps at the doors it passes (DoorSteps.past). half = how much room he needs beside him; own = the doors whose steps he may walk on.
func round_them(path: PackedVector2Array, cum: PackedFloat32Array, half: float, own := []) -> Dictionary:
	if list.is_empty() or path.size() < 2:
		return {}
	_lay_prints()
	var prints := func(p: Vector2) -> Array:
		var near: Array = _prints.get(Vector2i(floori(p.x / 2.0), floori(p.y / 2.0)), [])
		return near if own.is_empty() else near.filter(func(F): return (F.at as Vector2).distance_to(own[0]) > 0.1 and (F.at as Vector2).distance_to(own[1]) > 0.1)
	for p in path:
		if _prints.has(Vector2i(floori(p.x / 2.0), floori(p.y / 2.0))):
			return DoorSteps.past(path, cum, prints, half, _room_at)
	return {}


## Is there room of r round this spot between the houses?
func _room_at(p: Vector2, r: float) -> bool:
	if _blocks.is_empty():
		for h in f.plots.houses:
			var poly := PackedVector2Array(h.poly)
			var box := Rect2(poly[0], Vector2.ZERO)
			for q in poly:
				box = box.expand(q)
			box = box.grow(1.0)
			for x in range(floori(box.position.x / 8.0), floori(box.end.x / 8.0) + 1):
				for y in range(floori(box.position.y / 8.0), floori(box.end.y / 8.0) + 1):
					if not _blocks.has(Vector2i(x, y)):
						_blocks[Vector2i(x, y)] = []
					_blocks[Vector2i(x, y)].append(poly)
	for poly: PackedVector2Array in _blocks.get(Vector2i(floori(p.x / 8.0), floori(p.y / 8.0)), []):
		if Geometry2D.is_point_in_polygon(p, poly):
			return false
		for k in poly.size():
			if Geometry2D.get_closest_point_to_segment(p, poly[k], poly[(k + 1) % poly.size()]).distance_squared_to(p) < r * r * 0.9:
				return false
	return true


# ---------------------------------------------------------------- the shapes and the iron

## A box one metre each way with four sides and nothing above or below (the solid stone under the stairs; the slabs lie on it).
static func side_mesh() -> ArrayMesh:
	if _side == null:
		_side = _box_mesh(false)
	return _side


## The same with a top and a bottom: one bar of a rail.
static func bar_mesh() -> ArrayMesh:
	if _bar == null:
		_bar = _box_mesh(true)
	return _bar


static func _box_mesh(closed: bool) -> ArrayMesh:
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var C := PackedColorArray()
	var U := PackedVector2Array()
	var I := PackedInt32Array()
	for axis in ([0, 1, 2] if closed else [0, 2]):
		for s: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = s
			var a := Vector3.ZERO
			a[(axis + 1) % 3] = 0.5
			var b := Vector3.ZERO
			b[(axis + 2) % 3] = 0.5
			var at := V.size()
			for q: Vector3 in [-a - b, a - b, a + b, -a + b]:
				V.append(n * 0.5 + q)
				N.append(n)
				C.append(Color.WHITE)
				U.append(Vector2.ZERO)
			I.append_array([at, at + 2, at + 1, at, at + 3, at + 2] if s > 0.0 else [at, at + 1, at + 2, at, at + 2, at + 3])   # (Godot's front faces wind clockwise)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V
	arr[Mesh.ARRAY_NORMAL] = N
	arr[Mesh.ARRAY_COLOR] = C
	arr[Mesh.ARRAY_TEX_UV] = U
	arr[Mesh.ARRAY_TEX_UV2] = U
	arr[Mesh.ARRAY_INDEX] = I
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


static func iron() -> ShaderMaterial:
	if _iron == null:
		DoorSteps.ready()
		_iron = ShaderMaterial.new()
		_iron.shader = load("res://shaders/rail_iron.gdshader")
		for k in ["iron", "pale", "rust"]:
			var c: Array = DoorSteps.cfg.rail[k]
			_iron.set_shader_parameter(k, Color(c[0], c[1], c[2]))
		for k in ["metal", "shine"]:
			_iron.set_shader_parameter(k, float(DoorSteps.cfg.rail[k]))
		var sh: Array = DoorSteps.cfg.rail.in_shade
		_iron.set_shader_parameter("in_shade", Vector3(sh[0], sh[1], sh[2]))
	return _iron
