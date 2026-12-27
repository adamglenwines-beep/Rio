class_name LaneSurface
extends RefCounted
## Follow-on C (v1.153): dirt first, paving later. Rules only; numbers in data/play.json lane_surface.
## A stretch of lane takes the look of the houses along it: the average level of the houses on that lane
## whose fronts are within `near` metres, turned into one of the piazza's paving looks (towns.json levels:
## 1 beaten earth, 2 rough paving, 3 stone paving, 4 cobbles, 5 marble) by `looks` ({house level: look}).
## A stretch with no house near is `bare` (beaten earth).

static func look_at(p: Vector2, houses: Array, C: Dictionary) -> int:
	var near := float(C.get("near", 14.0))
	var sum := 0.0
	var n := 0
	for e in houses:
		if (e[0] as Vector2).distance_to(p) <= near:
			sum += float(e[1])
			n += 1
	if n == 0:
		return int(C.get("bare", 1))
	var lv := clampi(int(round(sum / n)), 1, 5)
	return int((C.get("looks", {}) as Dictionary).get(str(lv), lv))
