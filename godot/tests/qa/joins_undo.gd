extends "res://tests/qa/joins_count.gd"
## KA3: is a join the same whichever way it came about? In a saved town a road, a small piazza, a quay and a pier are built where they meet something that stands, alone and
## two at a time in both orders, and pulled down again in both orders. What is drawn (every stone near them and every bit of paving) must be the same for both orders, as it was
## before once they are gone, and the same after saving and loading. It needs a window (without one Godot forgets where a stone lies).
##   godot --path godot --rendering-method gl_compatibility -- --play --plotdraw --askplots --qa=res://tests/qa/joins_undo.gd --qasave=late

const SLOT := "joinsundo"
static var kept := {}                      # carried over the load
var m: Node
var bad := 0
var checks := 0
var spots := []                            # what is built and where: each thing's own words


func run(main) -> void:
	m = main
	m.get_viewport().disable_3d = true
	f = m.field
	Play.cfg["autosave"] = false
	Play.cfg.arrivals.first_families = 200
	await _still()
	if not kept.is_empty():
		_same("after saving and loading", kept.look, await _look())
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path(SLOT)))
		print("Joins built and pulled down: %d checks, %d failed" % [int(kept.checks) + checks, int(kept.bad) + bad])
		m.get_tree().quit(0 if bad + int(kept.bad) == 0 else 1)
		return
	for tid in Towns.ids():
		var b := Towns.book(tid)
		b.purse = 90000
		for g in ["stone", "wood", "lime"]:
			b.stock[g] = 5000
	var base := await _look()
	_same("drawn twice", base, await _look(true))
	var ways := {}
	for kind: String in ["quay", "road", "piazza", "pier"]:
		var way := _find(kind)
		if way.is_empty():
			print("JU no place for a ", kind)
			continue
		ways[kind] = way
		var said := await _build(kind, way)
		if said != "":
			print("JU the %s could not be built: %s" % [kind, said])
			ways.erase(kind)
			continue
		var one := await _look()
		print("JU %s at %s: %d stones and bits of floor are different" % [kind, way.at, _apart(base, one).size()])
		await _gone(kind)
		_same("a %s built and pulled down" % kind, base, await _look())
		await _build(kind, way)
		_same("the same %s once more" % kind, one, await _look())
		await _gone(kind)
	# two at one join: the quay with a road, a pier from the quay's edge, a piazza beside the road, each way round
	for pair: Array in [["quay3", "road2"], ["quay", "pier2"], ["road", "piazza2"]]:
		if pair[0] == "quay3":
			ways["quay3"] = _find("quay3")
		if ways.get(pair[0], {}).is_empty():
			print("JU no place for a ", pair[0])
			continue
		await _build(pair[0], ways[pair[0]])
		var way := _find(pair[1], ways[pair[0]])
		if way.is_empty() or await _build(pair[1], way) != "":
			print("JU no place for a %s at the new %s" % [pair[1], pair[0]])
			await _gone(pair[0])
			continue
		var both := await _look()
		if pair[1] == "pier2":                                   # (nothing can start from a quay that is not there: only the one way round)
			await _gone(pair[1])
			await _build(pair[1], way)
			_same("%s and %s, the second once more" % pair, both, await _look())
			await _gone(pair[1])
			await _gone(pair[0])
			_same("%s and %s pulled down" % pair, base, await _look())
			continue
		await _gone(pair[0], true)
		var second := await _look()
		if await _build(pair[0], ways[pair[0]], true) == "":
			_same("%s and %s the other way round" % pair, both, await _look())
			await _gone(pair[1])
			await _gone(pair[0])
		else:
			print("JU a %s can not be built after the %s" % pair)
			await _gone(pair[1])
		_same("%s and %s pulled down" % pair, base, await _look())
		if second == both:
			print("JU nothing seen of the %s" % pair[0])
	for kind in ["quay", "road"]:
		if ways.has(kind):
			await _build(kind, ways[kind])
	kept = {"look": await _look(), "bad": bad, "checks": checks}
	f.save_game(SLOT)
	f.load_game(SLOT)


func _still() -> void:
	f.refresh()
	f.finish_steps()
	for i in 4:
		await m.get_tree().process_frame


## Everything drawn that belongs to a join, as words that can be compared. again = all of it is drawn anew.
func _look(again := false) -> Dictionary:
	if again:
		f._f2_checking = true
	await _still()
	f._f2_checking = false
	paving.clear()
	stones.clear()
	_gather()
	var out := {}
	for sq in stones:
		for s in stones[sq]:
			out["%s %.2f %.2f %.2f %.2f" % [s.of, s.at.x, s.at.y, s.y, s.hx]] = true
	for sq in paving:
		for t in paving[sq]:
			var c: Vector3 = (t[0] + t[1] + t[2]) / 3.0
			out["floor %s %.2f %.2f %.2f" % [t[3], c.x, c.z, c.y]] = true
	return out


static func _apart(a: Dictionary, b: Dictionary) -> Array:
	var near := func(k: String, D: Dictionary) -> bool:           # (rounded the other way: a hundredth either side)
		if D.has(k):
			return true
		var w := k.rsplit(" ", true, 4) if not k.begins_with("floor") else k.rsplit(" ", true, 3)
		var n := w.size() - 1
		for j in int(pow(3.0, n)):
			var t := j
			var v := PackedStringArray([w[0]])
			for q in range(1, n + 1):
				v.append("%.2f" % (float(w[q]) + (t % 3 - 1) * 0.01))
				t /= 3
			if D.has(" ".join(v)):
				return true
		return false
	return a.keys().filter(func(k): return not near.call(k, b)) + b.keys().filter(func(k): return not near.call(k, a))


func _same(what: String, a: Dictionary, b: Dictionary) -> void:
	checks += 1
	var d := _apart(a, b)
	if d.is_empty():
		print("JU ok: ", what)
		return
	bad += 1
	print("JU FAILED: %s: %d of %d are not the same: %s" % [what, d.size(), a.size(), ", ".join(d.slice(0, 6))])


func _build(kind: String, way: Dictionary, last := false) -> String:
	var k := kind.trim_suffix("2").trim_suffix("3")
	var said := ""
	if k == "road":
		f.plots.add_path(way.pts, false)
	elif k == "piazza":
		said = f.place_piazzetta(way.poly)
	elif k == "pier":
		var P: Dictionary = f.pier_plan(way.pts[0], way.pts[1])
		said = str(P.why)
		if said == "":
			said = f.place_pier(P)
	else:
		var P: Dictionary = f.quays().look(way.pts, [])
		said = str(P.why)
		if said == "":
			said = f.quays().build(P)
		if said == "":
			(f.services[-1] as Dictionary).erase("laying")
			f._save_services()
			f.quays_changed()
	f.refresh(k == "road")
	f.finish_steps()
	if said == "" and k != "road":
		way["it"] = f.services[-1]
	way["was"] = f.plots.paths.size() - 1
	built[k] = way
	return said


var built := {}


func _gone(kind: String, first := false) -> void:
	var k := kind.trim_suffix("2").trim_suffix("3")
	var way: Dictionary = built[k]
	if k == "road":
		f.plots.remove_path(way.was)
		f.refresh()
	else:
		if not f.remove_service(way.it.at, way.it):
			print("JU the %s does not go: %s" % [kind, f.note])
	f.refresh(false)
	f.finish_steps()


## A place where this can be built so that it meets something. by = where the other one of the two stands.
func _find(kind: String, by := {}) -> Dictionary:
	var L := []
	for s in f.services:
		if str(s.kind) == "quay" or Towns.has_piazza(str(s.kind)) and s.has("pad_y"):
			L.append(s)
	if not by.is_empty() and by.has("it"):
		L = [by.it]
	match kind.trim_suffix("2").trim_suffix("3"):
		"road":
			for s in L:
				var ring := PackedVector2Array(s.poly) if str(s.kind) == "quay" else (f.meets().surf[f.meets().number(s.at)].ring as PackedVector2Array if f.meets().number(s.at) >= 0 else PackedVector2Array())
				for i in ring.size():
					var a := ring[i]
					var b := ring[(i + 1) % ring.size()]
					if a.distance_to(b) < 1.5:
						continue
					for u: float in [0.5, 0.3, 0.7]:
						var p := a.lerp(b, u)
						var out := (b - a).normalized().orthogonal()
						if Geometry2D.is_point_in_polygon(p + out * 0.3, ring):
							out = -out
						for turn: float in [0.0, 0.5, -0.5]:
							for far: float in [14.0, 8.0]:
								var to := p + out.rotated(turn) * far
								if _free(p + out * 1.8, to, 2.0):
									return {"at": p, "pts": PackedVector2Array([to, p - out * 1.5])}
		"piazza":
			var lanes: Array = range(f.plots.lines.size())
			lanes.reverse()                                        # (the new road first)
			for li in lanes:
				var N: Dictionary = f.plots.lines[li]
				for i in range(4, N.pts.size() - 4, 3):
					for sd: float in [1.0, -1.0]:
						var n: Vector2 = N.nrm[i] * sd
						var t := n.orthogonal()
						var c: Vector2 = N.pts[i] + n * (f.plots.half_w + 4.0)
						var P := PackedVector2Array([c - t * 4.0 - n * 3.9, c + t * 4.0 - n * 3.9, c + t * 4.0 + n * 4.0, c - t * 4.0 + n * 4.0])
						if str(f.piazzetta_plan(P).why) == "":
							return {"at": c, "poly": P}
		"pier":
			var whys := {}
			for s in L:
				if not str(s.kind) == "quay":
					continue
				for i in s.pts.size() - 1:
					var a: Vector2 = s.pts[i]
					var b: Vector2 = s.pts[i + 1]
					for u: float in [0.5, 0.25, 0.75]:
						for sd: float in [1.0, -1.0]:
							var p := a.lerp(b, u)
							for far: float in [14.0, 9.0, 20.0]:
								var q := p + (b - a).normalized().orthogonal() * sd * far
								var why := str(f.pier_plan(p, q).why)
								if why == "":
									return {"at": p, "pts": [p, q]}
								whys[why] = int(whys.get(why, 0)) + 1
			print("JU why no pier: ", whys)
		"quay":
			if kind == "quay3":                                    # (one with open ground behind it, for a road to come on to)
				for li in f.plots.lines.size():
					for far: float in [12.0, 9.0]:
						var got := _quay_at(li, far, true)
						if not got.is_empty():
							return got
				return {}
			for far: float in [20.0, 12.0, 9.0]:
				for li in f.plots.lines.size():
					var got := _quay_at(li, far)
					if not got.is_empty():
						return got
	return {}


func _quay_at(li: int, far: float, inland := false) -> Dictionary:
	var N: Dictionary = f.plots.lines[li]
	for i in range(0, N.pts.size(), 4):
		for k in 24:
			var p: Vector2 = N.pts[i] + Vector2.from_angle(TAU * k / 24.0) * (13.0 if inland else 9.0)
			if absf(f.height_raw(p.x, p.y)) > 1.2 or f.services.any(func(s): return (s.at as Vector2).distance_to(p) < 22.0):
				continue
			for j in 8:
				var q := p + Vector2.from_angle(TAU * j / 8.0) * far
				if inland and (f.plots.lane_dist(p) < 7.0 or f.plots.lane_dist(q) < 7.0 or f.plots.lane_dist((p + q) * 0.5) < 7.0):
					continue
				var P: Dictionary = f.quays().look([p, q], [])
				if str(P.why) == "" and f.quays().check(P, true) == "":
					return {"at": p, "pts": [p, q]}
	return {}


func _free(a: Vector2, to: Vector2, off: float) -> bool:
	var y0 := PlotField.height(a.x, a.y)
	for t in 13:
		var q := a.lerp(to, t / 12.0)
		var y := PlotField.height(q.x, q.y)
		if y < 0.6 or absf(y - y0) > 3.5 or (t > 1 and f.plots.lane_dist(q) < off):
			return false
		for h in f.plots.houses:
			if (h.c as Vector2).distance_to(q) < 6.0:
				return false
		for s in f.services if t > 3 else []:
			if not str(s.kind) == "quay" and not Towns.has_piazza(str(s.kind)) and (s.at as Vector2).distance_to(q) < 9.0:
				return false
	return true
