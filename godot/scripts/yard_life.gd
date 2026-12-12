class_name YardLife
extends RefCounted
## Things in the yards (v1.32): pots, washing lines, woodpiles, barrels, benches and wells
## behind the houses. Rules only: this file draws nothing and knows nothing about the scene.
## Content and numbers are in data/yards.json.
##
## Each stretch of house wall that looks onto open ground (not a lane, not a neighbour) is
## walked from end to end; where there is room, a thing is chosen by what the house is used
## for. Each courtyard with enough open ground gets a well.

static var cfg := {}
static var on := true            # things on or off; kept while the scene is switched


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/yards.json"))


## `plots`: the worked-out town (plots.gd). `stretches`: walls to furnish, each {p, dir, out,
## len (Vector2s and metres), use, seed}. `level_ok`: (Vector2) -> bool, is the ground there
## fit to stand things on (empty = everywhere). Returns a list of things: {kind, at, dir, out,
## prop, variant, turn, seed} and for washing also {to, pole}.
static func plan(plots: Plots, stretches: Array, level_ok: Callable) -> Array:
	ready()
	var out := []
	if not on or plots._nx == 0:
		return out
	# where houses stand, on the same raster as the lanes
	var nx: int = plots._nx
	var nz: int = plots._nz
	var cell: float = plots._cell
	var org := Vector2(plots._ox, plots._oz)
	var occ := PackedByteArray()
	occ.resize(nx * nz)
	for h in plots.houses:
		var hs: Vector2 = plots.rs(h.poly[0]) - h.poly[0]        # to the plots' raster (J2)
		var lo := Vector2(1e9, 1e9)
		var hi := Vector2(-1e9, -1e9)
		for q in h.poly:
			lo = lo.min(q + hs)
			hi = hi.max(q + hs)
		for iz in range(maxi(0, int((lo.y - org.y) / cell)), mini(nz, int((hi.y - org.y) / cell) + 1)):
			for ix in range(maxi(0, int((lo.x - org.x) / cell)), mini(nx, int((hi.x - org.x) / cell) + 1)):
				if Plots._inside(h.poly, org + Vector2(ix + 0.5, iz + 0.5) * cell - hs):
					occ[iz * nx + ix] = 1
	var built := func(p: Vector2) -> bool:
		p = plots.rs(p)
		var ix := int(floor((p.x - org.x) / cell))
		var iz := int(floor((p.y - org.y) / cell))
		return ix >= 0 and iz >= 0 and ix < nx and iz < nz and occ[iz * nx + ix] != 0
	var open := func(p: Vector2) -> bool:
		return not built.call(p) and plots.lane_at(p) == 0 and (not level_ok.is_valid() or level_ok.call(p))
	var rng := RandomNumberGenerator.new()
	var T: Dictionary = cfg.things
	for s in stretches:
		rng.seed = int(s.seed)
		var u: float = float(cfg.from_corner) + rng.randf() * 1.5
		var end: float = float(s.len) - float(cfg.from_corner)
		var use: String = s.use
		while u < end:
			if rng.randf() > float(cfg.fill):
				u += rng.randf_range(1.0, 3.0)
				continue
			# pick a kind by weight, then see whether it fits here
			var total := 0.0
			for k in T:
				total += float(T[k].weight.get(use, 0.0))
			var pick := rng.randf() * total
			var kind := ""
			for k in T:
				pick -= float(T[k].weight.get(use, 0.0))
				if pick <= 0.0:
					kind = k
					break
			if kind == "":
				break
			var t: Dictionary = T[kind]
			var along: float = t.along
			var fits := u + along <= end
			var d := 0.25
			while fits and d <= float(t.deep):
				for f in [0.0, 0.5, 1.0]:
					if not open.call(s.p + s.dir * (u + along * f) + s.out * d):
						fits = false
				d += 0.5
			if not fits:
				u += 0.7
				continue
			var item := {"kind": kind, "at": s.p + s.dir * (u + along * 0.5), "dir": s.dir, "out": s.out,
				"prop": t.get("prop", ""), "turn": float(t.get("turn", 0.0)), "variant": "", "seed": rng.randi(), "along": along}
			var vs: Array = t.get("variants", [])
			if vs.size() > 0:
				item.variant = vs[rng.randi() % vs.size()]
			if kind == "washing":
				var reach := 0.25
				while reach < float(cfg.washing.reach) and open.call(item.at + s.out * (reach + 0.5)):
					reach += 0.5
				item["pole"] = not built.call(item.at + s.out * (reach + 0.5))
				item["to"] = item.at + s.out * (reach + (0.0 if item.pole else 0.25))
			out.append(item)
			u += along + rng.randf_range(float(cfg.gap_from), float(cfg.gap_to))
	# wells: the roomiest spots of the courtyards
	var W: Dictionary = cfg.well
	var clear: float = W.clear
	var spots := []
	var z := org.y + 1.0
	while z < org.y + nz * cell:
		var x := org.x + 1.0
		while x < org.x + nx * cell:
			var p := plots.ws(Vector2(x, z))
			if plots.enclosed_at(p) and open.call(p):
				var room := 0.0
				var ok := true
				while ok and room < 8.0:
					for a in 8:
						if not open.call(p + Vector2.from_angle(a * TAU / 8.0) * (room + 0.6)):
							ok = false
					if ok:
						room += 0.6
				if room >= clear:
					spots.append([room, p])
			x += 1.0
		z += 1.0
	spots.sort_custom(func(a, b): return a[0] > b[0])
	var wells := []
	for sp in spots:
		var far := true
		for w in wells:
			if (w as Vector2).distance_to(sp[1]) < float(W.apart):
				far = false
		if far:
			wells.append(sp[1])
			out.append({"kind": "well", "at": sp[1], "dir": Vector2.RIGHT, "out": Vector2.DOWN, "prop": "well", "turn": 0.0, "variant": "", "seed": 1, "along": 1.6})
	return out
