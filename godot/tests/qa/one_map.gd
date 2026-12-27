extends RefCounted
## F1: the one walking map (plot_field.gd, walk_facts and walk_map), tried on a saved town, with no window:
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/one_map.gd [--facts=<file>]
## --facts=<file>: every house with its town and how far it walks for each need, and 80 ways between houses and buildings, written to a file, so
## that two versions of the game can be laid beside each other (tools/run/one_map_compare.py old new).
## Then things are changed one at a time (a piazza raised and lowered, a stall moved, a building taken away, a lane drawn, a house gone, switches).
## After each, the map that is remembered must be the one that would be made now, and all 80 ways must be the ways on it.
const QA := preload("res://tests/qa/qa.gd")
var m
var f: PlotField
var bad := 0


func run(m_) -> void:
	m = m_
	f = m.field
	for i in 6:
		await m.get_tree().process_frame
	var file: String = QA.arg("facts", "")
	if file != "":
		_write(file)
	if f.has_method("walk_facts"):
		_changes()
	else:
		_old_changes()
	print("One map: %s" % ("PASS" if bad == 0 else "FAIL, %d wrong" % bad))
	m.get_tree().quit()


## 80 pairs of doors and buildings, always the same ones for the same town.
func _pairs() -> Array:
	var a := []
	for h in f.plots.houses:
		if str(h.kind) != "annex":
			a.append(h.m)
	var b := []
	for s in f.services:
		if not s.has("site"):
			b.append(s.at)
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 80
	while out.size() < 80:
		var p: Vector2 = a[rng.randi() % a.size()]
		var q: Vector2 = b[rng.randi() % b.size()]
		if Island.which(p.x, p.y) == Island.which(q.x, q.y):
			out.append([p, q])
	return out


func _write(file: String) -> void:
	var town := f.households_town()
	var eff := f.households.house_efforts(town)
	var out := {"houses": [], "ways": []}
	for h in town.houses:
		var row := {"id": str(h.id), "at": [h.at.x, h.at.y], "town": int(h.get("town", 0)), "nearest": f.owner_town(h.at, true)}
		for need in eff:
			row[need] = snappedf(minf(float(eff[need].get(h.id, INF)), 99999.0), 0.01)
			row["reach_" + need] = float(Households.cfg.needs[need].reach)
		out.houses.append(row)
	for p in _pairs():
		var w := f.land_way_at(p[0], p[1])
		out.ways.append([p[0].x, p[0].y, p[1].x, p[1].y, snappedf(minf(float(w.effort), 99999.0), 0.01), snappedf(minf(float(w.get("cart", INF)), 99999.0), 0.01)])
	var fa := FileAccess.open(file, FileAccess.WRITE)
	fa.store_string(JSON.stringify(out, " "))
	fa.close()
	print("One map: %d houses and %d ways written to %s" % [out.houses.size(), out.ways.size(), file])


## The ways as the game gives them now, and as a map made from nothing gives them (the smaller things it remembers are emptied first).
func _same(what: String) -> void:
	var got := []
	for p in _pairs():
		got.append(f.land_way_at(p[0], p[1]))
	var known := int(f.call("walk_facts").walk_key)
	f._joins_for = 0
	f._stairs_kept = {}
	f._lane_ys_key = 0
	f.quays()._ways = {}
	f._lane_heights()
	var lanes := f._hh_lanes()
	var pz := Households.piazzas_of(f._hh_services())
	var key := int((load("res://scripts/households.gd") as GDScript).call("map_key", lanes, pz))
	if f.has_method("feet") and "solid_key" in f.call("feet"):   # P1: the houses and buildings by the sea are part of what it is known by
		f.call("feet").look_walls()
		key = hash([key, f.call("feet").solid_key])
	var keep := Households.graph_keep
	Households.graph_keep = false
	var fresh := Households.new()
	fresh.set_lanes(lanes, pz)
	var old := 0
	var all := _pairs()
	for i in all.size():
		var want := Haul.land_way(all[i][0], all[i][1], func(x: float, z: float) -> float: return PlotField.height(x, z), fresh)
		if str(got[i].effort) != str(want.effort) or str(got[i].get("cart")) != str(want.get("cart")):
			old += 1
	Households.graph_keep = keep
	var ok := old == 0 and key == known
	bad += 0 if ok else 1
	print("One map: %s: %s (%d of 80 ways out of date, the map %s)" % [what, "ok" if ok else "WRONG", old, "is the one of now" if key == known else "is an old one"])


func _well() -> Dictionary:
	for s in f.services:
		if Towns.is_well(str(s.kind)) and s.has("pad_y") and not s.has("site"):
			return s
	return {}


func _changes() -> void:
	Towns.book(0).stock["stone"] = 5000
	Towns.book(0).purse = 50000
	_same("as loaded")
	var w := _well()
	for up in [true, true, false]:
		var y0 := float(w.pad_y)
		var why := f.nudge_piazza(w, up)
		_same("the piazza %s from %.2f to %.2f m%s" % ["raised" if up else "lowered", y0, float(w.pad_y), "" if why == "" else " (" + why + ")"])
	for s in f.services:
		if Towns.is_stall(str(s.kind)) and int(s.get("town", 0)) == int(w.get("town", 0)):
			s.at = (s.at as Vector2) + Vector2(1.5, 0.0)
			_same("a stall pushed 1.5 m aside")
			break
	for s in f.services:
		if str(s.kind) in ["mill", "olive_press", "salting_house"]:
			var at: Vector2 = s.at
			f.remove_service(at)
			_same("the %s taken away" % str(s.kind).replace("_", " "))
			break
	var best = null
	for h in f.plots.houses:
		if str(h.kind) != "annex" and (best == null or (h.m as Vector2).distance_to(w.at) < (best.m as Vector2).distance_to(w.at)):
			best = h
	var fewer := f.plots.houses.filter(func(h): return h != best)
	var was: Array = f.plots.houses
	f.plots.houses = fewer
	f.call("_stand", fewer)
	_same("the house nearest the well gone")
	f.plots.houses = was
	f.call("_stand", was)
	_same("and back")
	f.plots.add_path([(best.m as Vector2) + Vector2(-30, 25), (best.m as Vector2) + Vector2(20, 40)], false)
	f.refresh(true)
	_same("a lane drawn")
	StoneRun.set_on("walk", false)
	_same("Open ground walking off")
	StoneRun.set_on("walk", true)
	_same("and on again")


## The same first question of a version from before F1: how many ways are out of date once a piazza is raised?
func _old_changes() -> void:
	Towns.book(0).stock["stone"] = 5000
	var w := _well()
	for p in _pairs():
		f.land_way_at(p[0], p[1])
	f.nudge_piazza(w, true)
	var fresh := Households.new()
	fresh.set_lanes(f._hh_lanes(), Households.piazzas_of(f._hh_services()))
	var old := 0
	for p in _pairs():
		var got: Dictionary = f.land_way_at(p[0], p[1])
		var want := Haul.land_way(p[0], p[1], func(x: float, z: float) -> float: return PlotField.height(x, z), fresh)
		if str(got.effort) != str(want.effort) or str(got.get("cart")) != str(want.get("cart")):
			old += 1
	print("One map (a version before F1): the piazza raised: %d of 80 ways out of date" % old)
