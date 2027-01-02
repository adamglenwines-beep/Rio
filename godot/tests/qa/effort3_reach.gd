extends RefCounted
## DEMO-EFFORT3 (3 Jan 2027, Adam: "Do report: how much would this change on island of manarola as example IF we did change it"): a report only, nothing in the game changes. In a saved town: which
## homes have which wells and stalls in reach, by the rule as it is and by two others. The rule counts a walk as its metres and climb (8) for each metre of height, up or down the same
## (Households.effort). Up and back down that is the mean of the two ways.
##   today     8 for each metre up and 8 for each metre down
##   as walked what everybody walks now: 8 for each metre up, nothing going down. There and back each metre of height is climbed once, so the mean of the two ways is 4 for each metre of height
##   level     height not counted at all, to show how much the climb decides already
##   godot --headless --path godot -s tests/qa/light.gd -- --land=manarola --light=<slot> --qa=res://tests/qa/effort3_reach.gd
var f


## One rule: {"need|well or stall": {house: effort}}, and of the lanes how many metres have a well in reach. Asked of the need's own rule (Households.house_efforts), one well or stall at a time.
func _look(climb: float) -> Dictionary:
	Households.cfg.effort.climb = climb                       # (the game's walking map is made anew for it: field_walks _walk_marks)
	f._walk_held = 0
	var town: Dictionary = f.households_town()
	var all: Array = town.services
	var out := {}
	for need in ["water", "food"]:
		for s in all:
			if s.has("site") or not (Households.cfg.needs[need].from as Array).has(str(s.kind)):
				continue
			var got: Dictionary = f.households.house_efforts(town.merged({"services": [s]}, true), [need])
			out["%s|%s at %s" % [need, str(s.kind), str((s.at as Vector2).round())]] = got[need]
	var reach := float(Households.cfg.needs.water.reach)
	var spots := []
	var long := []
	for l in town.lanes:
		var pts: Array = Array(l.pts) if l is Dictionary else Array(l)
		for i in pts.size() - 1:
			var a := Vector2(pts[i].x, pts[i].z if pts[i] is Vector3 else pts[i].y)
			var b := Vector2(pts[i + 1].x, pts[i + 1].z if pts[i + 1] is Vector3 else pts[i + 1].y)
			var n := maxi(1, int(a.distance_to(b) / 2.0))
			for k in n:
				var q := a.lerp(b, (k + 0.5) / n)
				spots.append({"id": str(spots.size()), "at": q, "y": PlotField.height(q.x, q.y), "town": int(Towns.ids()[0])})
				long.append(a.distance_to(b) / n)
	var eff: Dictionary = f.households.house_efforts(town.merged({"houses": spots}, true), ["water"])
	var wet := 0.0
	var sum := 0.0
	for i in spots.size():
		sum += long[i]
		wet += long[i] if float(eff.water[str(i)]) <= reach else 0.0
	out["lanes"] = [wet, sum]
	return out


func run(m) -> void:
	f = m.field
	for i in 20:
		await m.get_tree().process_frame
	var was := float(Households.cfg.effort.climb)
	var R := {"today": _look(was), "as walked": _look(was * 0.5), "level": _look(0.0)}
	Households.cfg.effort.climb = was
	# is this the rule's own answer? (the same measure as the daily sum's)
	var own: Dictionary = f.households.house_efforts(f.households_town(), ["water", "food"])
	var off := 0
	for need in ["water", "food"]:
		var reach := float(Households.cfg.needs[need].reach)
		var least := {}
		for k in R.today:
			if str(k).begins_with(need + "|"):
				for h in R.today[k]:
					least[h] = minf(float(least.get(h, INF)), float(R.today[k][h]))
		for h in least:
			off += int((float(least[h]) <= reach) != (float(own[need].get(h, INF)) <= reach))
	print("REACH: %d homes; the rule's own answer differs from this look at %d" % [f.plots.houses.filter(func(h): return str(h.get("kind", "")) != "annex").size(), off])
	for need in ["water", "food"]:
		var reach := float(Households.cfg.needs[need].reach)
		for name_ in R:
			var pairs := 0
			var gain := {}
			var lose := {}
			var none := 0
			var has := {}
			var far := 0.0
			for k in R[name_]:
				if not str(k).begins_with(need + "|"):
					continue
				for h in R[name_][k]:
					var now: bool = float(R[name_][k][h]) <= reach
					var before: bool = float(R.today[k][h]) <= reach
					pairs += int(now)
					has[h] = bool(has.get(h, false)) or now
					if float(R[name_][k][h]) < INF:
						far = maxf(far, float(R[name_][k][h]))
					if now and not before:
						gain[h] = int(gain.get(h, 0)) + 1
					if before and not now:
						lose[h] = int(lose.get(h, 0)) + 1
			for h in has:
				none += int(not has[h])
			print("REACH %s, %s (limit %d): %d home-and-place pairs in reach; homes that gain one or more %d, lose one or more %d, homes with none in reach %d; the farthest walk %.0f" % [need, name_, int(reach), pairs, gain.size(), lose.size(), none, far])
	for name_ in R:
		print("REACH lanes, %s: %.0f of %.0f m of lane have a well in reach" % [name_, R[name_].lanes[0], R[name_].lanes[1]])
	for k in R.today:
		if k != "lanes":
			print("REACH place %s: today %d homes, as walked %d, level %d" % [k, _n(R.today[k], k), _n(R["as walked"][k], k), _n(R.level[k], k)])
	m.get_tree().quit(0)


func _n(per: Dictionary, k: String) -> int:
	var reach := float(Households.cfg.needs[k.get_slice("|", 0)].reach)
	return per.values().filter(func(e): return float(e) <= reach).size()
