extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## KA1 (26 Dec 2026): houses of bare stone go up to level 2, one by one, and their foot changes over: what lies there afterwards is held against a drawing of
## everything from nothing. godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/foot_upgrade.gd

func run(m) -> void:
	var f = m.field
	for i in 10:
		await m.get_tree().process_frame
	PlotField.spread = false
	f.refresh()
	f._draw_house_feet()
	var bad := 0
	var bare: Array = f.plots.houses.filter(func(h: Dictionary) -> bool: return f.house_nodes.has(h.key) and not h.has("cottage") and f.house_bare(h))
	var places: Array = bare.map(func(h: Dictionary) -> Vector2: return h.m)
	print("QA feet: %d of %d houses are bare stone" % [bare.size(), f.plots.houses.size()])
	for at: Vector2 in places:
		var h := _house(f, at)
		var old := _look(f, h)
		f.households.house_levels[f.house_id(h)] = 2
		f.refresh()
		f._draw_house_feet()
		h = _house(f, at)
		if f.house_bare(h):                                   # (it has no level of its own: an annex)
			print("QA feet: %.1f,%.1f stays of bare stone (%s, level %d)" % [at.x, at.y, h.get("kind", ""), int(h.get("level", 1))])
			continue
		var made: int = f.soft_foot.made
		var now := _look(f, h)
		var after := _all(f)
		f._feet_sig = 0
		f._draw_house_feet()
		var same := after == _all(f)
		var ok: bool = same and not f.house_bare(h) and int(old[1]) == 0 and int(now[2]) == 0
		bad += 0 if ok else 1
		print("QA feet: %s at %.1f,%.1f to level 2: points on bare stone %d -> %d, on plaster %d -> %d, houses done again %d, as drawn from nothing: %s" % ["PASS" if ok else "FAIL", at.x, at.y, old[2], now[2], old[1], now[1], made, same])
	print("QA feet: %s, %d of %d houses went wrong" % ["PASS" if bad == 0 and not places.is_empty() else "FAIL", bad, places.size()])
	m.get_tree().quit()


func _house(f, at: Vector2) -> Dictionary:
	for h in f.plots.houses:
		if (h.m as Vector2).distance_to(at) < 0.05 and not h.has("cottage"):
			return h
	return {}


## What lies at one house: [its number, wall points of a painted house, of a bare one].
func _look(f, h: Dictionary) -> Array:
	var was: Array = f.soft_foot._kept.get(str(h.m), [0, 0, {}, null])
	var n := [was[1], 0, 0]
	var o: Dictionary = was[2]
	for i in (o.v.size() if o.has("v") else 0):
		if o.uv2[i].x > 0.5:
			n[2 if o.c[i].a < 0.5 else 1] += 1
	return n


## What lies at every house and in every square of ground, by their numbers.
func _all(f) -> Array:
	var a := []
	for k in f.soft_foot._kept:
		a.append([k, f.soft_foot._kept[k][1]])
	for k in f.soft_foot._cells:
		a.append([str(k), f.soft_foot._cells[k][0]])
	a.sort()
	return a
