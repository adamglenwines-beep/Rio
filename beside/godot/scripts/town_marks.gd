extends RefCounted
## V3 (25 Dec 2026): a mark for each town that says what it is drawn from, so that only the town where something changed is drawn again.
## A town's ground is its island: what stands on one never touches what stands on another. After each rebuild gather() sorts houses, lanes, paving and
## buildings by island and writes down what each island's part of the picture depends on. A drawing step asks same(step, island, key) for each
## island, leaves the pieces that are the same standing, hangs the new ones with hang() and says done().
## Drawing only: no rule asks here. (Used by preload, without a class_name, so that no checkout has to be imported anew for it.)

const Pace := preload("res://scripts/pace.gd")

var f: PlotField
var by := {}                             # island -> {"houses", "lanes" (their numbers), "wedges", "services", "geo", "life", "ways", "places"}
var _keys := {}                          # step -> {island: what it was last drawn from}
var drawn := {}                          # step -> islands drawn so far, and "kept": left standing (for the checks)
var kept := {}


func _init(field: PlotField) -> void:
	f = field


func _isle(k: int) -> Dictionary:
	if not by.has(k):
		by[k] = {"houses": [], "lanes": [], "wedges": [], "services": [], "geo": 0, "life": 0, "ways": 0, "places": 0}
	return by[k]


## geo and life: for each house what its shape and what its yard depend on (PlotField._f2_begin has them at hand).
func gather(geo: PackedStringArray, life: PackedStringArray, places: Array) -> void:
	by = {}
	var G := {}
	var L := {}
	for i in f.plots.houses.size():
		var h: Dictionary = f.plots.houses[i]
		var k := PlotField.isle_at(h.c)
		_isle(k).houses.append(h)
		if not G.has(k):
			G[k] = []
			L[k] = []
		G[k].append(geo[i])
		L[k].append(life[i])
	var W := {}
	for li in f.plots.lines.size():
		var pts: PackedVector2Array = f.plots.lines[li].pts
		if pts.is_empty():
			continue
		var k := PlotField.isle_at(pts[0])
		_isle(k).lanes.append(li)
		if not W.has(k):
			W[k] = [f.plots.half_w]
		W[k].append_array([li, f.plots.paths[li], f.plots.lines[li], f.lane_ys[li] if li < f.lane_ys.size() else null])
	for w in f.plots.wedges:
		_isle(PlotField.isle_at(w[0])).wedges.append(w)
	var P := {}
	for i in f.services.size():
		var k := PlotField.isle_at(f.services[i].at)
		_isle(k).services.append(f.services[i])
		if not P.has(k):
			P[k] = []
		P[k].append(places[i])
	for i in range(f.services.size(), places.size()):           # N14, N15: filled gaps
		var k := PlotField.isle_at(places[i][1])
		_isle(k)
		if not P.has(k):
			P[k] = []
		P[k].append(places[i])
	for p in Levelling.pads:
		var k := PlotField.isle_at(p.at)
		if not P.has(k):
			_isle(k)
			P[k] = []
		P[k].append(p)
	for k in by:
		by[k].geo = hash(G.get(k, []))
		by[k].life = hash(L.get(k, []))
		by[k].ways = hash(W.get(k, []))
		by[k].places = hash(P.get(k, []))


## Is this island's part of a step drawn from the same as last time?
func same(step: String, isle: int, key: int) -> bool:
	var K: Dictionary = _keys.get_or_add(step, {})
	if K.has(isle) and K[isle] == key and not Pace.old and not f._f2_checking and PlotField.f2_on and not OS.get_cmdline_user_args().has("--noredrawskip"):
		kept[step] = int(kept.get(step, 0)) + 1
		return true
	return false


func done(step: String, isle: int, key: int) -> void:
	_keys.get_or_add(step, {})[isle] = key
	drawn[step] = int(drawn.get(step, 0)) + 1


## Everything is drawn again next time.
func forget(step := "") -> void:
	if step == "":
		_keys = {}
		by = {}
		drawn = {}
		kept = {}
	else:
		_keys.erase(step)


## An island's new piece takes the place of its old one.
static func hang(parent: Node3D, isle: int, piece: Node3D) -> void:
	for c in parent.get_children():
		if c.has_meta("isle") and int(c.get_meta("isle")) == isle and not c.is_queued_for_deletion():
			c.visible = false
			c.queue_free()
	if piece != null:
		piece.set_meta("isle", isle)
		piece.name = "Isle%d" % isle
		parent.add_child(piece)


## The pieces and marks of islands that have nothing any more.
func sweep(step: String, parent: Node3D) -> void:
	for c in parent.get_children():
		if c.has_meta("isle") and not by.has(int(c.get_meta("isle"))) and not c.is_queued_for_deletion():
			c.visible = false
			c.queue_free()
	var K: Dictionary = _keys.get(step, {})
	for k in K.keys():
		if not by.has(k):
			K.erase(k)
