extends RefCounted
## DEMO-EFFORT3 (3 Jan 2027): how long everybody takes up the steps and down again, in a saved town: water carriers, stall sellers, pickers (Movers' trips), shoppers and carriers with goods
## (the live plan), each beside what the carriers' own rule (Track.effort_of, households.json effort) gives for the same way; how fast they are drawn uphill, on the level and downhill; how many
## trips are sped up to fit into the day; and which shoppers' climb is cut off at the shopping reach. No window:
##   godot --headless --path godot -s tests/qa/light.gd -- --light=<slot> --qa=res://tests/qa/effort3_measure.gd [--all] (a line for every trip)
const QA := preload("res://tests/qa/qa.gd")
var f


func _rise(p: PackedVector2Array) -> Array:                 # [metres up, metres down, heights]
	var ys: PackedFloat32Array = f.feet().heights(p)
	var up := 0.0
	var down := 0.0
	for i in p.size() - 1:
		up += maxf(0.0, ys[i + 1] - ys[i])
		down += maxf(0.0, ys[i] - ys[i + 1])
	return [up, down, ys]


## Seconds out and back of a trip, in this version or an older one.
func _legs(t: Dictionary) -> Array:
	var even := float(t.len) / float(t.speed)
	return [float(t.get("go", even)), float(t.get("home", even))]


func run(m) -> void:
	var tree: SceneTree = m.get_tree()
	f = m.field
	RealCarry.on = true
	RealCarry.apply()
	Growth.speed = "paused"
	MoversView.on = true
	for i in 30:
		await tree.process_frame
	f.movers.dirty = true
	for i in 600:
		await tree.process_frame
		if not f.movers.dirty and not f.movers._building and not f.movers.trips.is_empty():
			break
	var sp := Movers.speed_of("people")
	var day_s := float(Coin.cfg.rent.every_seconds)
	var by := {}
	var steepest := {}
	print("EFFORT3: %d trips, %d houses, pace %.2f m/s, a day of %.0f s, home by %.0f s" % [f.movers.trips.size(), f.plots.houses.size(), sp, day_s, Movers.secs(float(RealCarry.cfg.others.home_by))])
	for t in f.movers.trips:
		var why := OneDay.why_of(t)
		var R := _rise(t.path)
		var rp: PackedVector2Array = (t.path as PackedVector2Array).duplicate()
		rp.reverse()
		var rys: PackedFloat32Array = (R[2] as PackedFloat32Array).duplicate()
		rys.reverse()
		var out := Track.effort_of(t.path, R[2]) / sp
		var back := Track.effort_of(rp, rys) / sp
		var L := _legs(t)
		var one_way := bool(t.get("one_way", false))
		var S: Dictionary = by.get_or_add(why, {"n": 0, "sped": 0, "late": 0, "cut": 0, "out": 0.0, "back": 0.0, "r_out": 0.0, "r_back": 0.0, "most": 0.0, "top": 0.0})
		S.n += 1
		S.sped += int(float(t.speed) > sp + 0.001)
		S.top = maxf(S.top, float(t.speed))
		S.late += int(float(t.end) > Movers.secs(float(RealCarry.cfg.others.home_by)) + 0.5)
		var wants := Movers.secs(8.0) - Movers.secs(8.0 - (float(Movers.cfg.dwell) if why == "water" else float(Gather.cfg.goods[str(t.good)].pick_h) if why == "gather" else float(Movers.cfg.seller_back) - float(Movers.cfg.seller_out) - 0.75))
		S.cut += int(float(t.stay) < wants - 1.0)
		S.out += L[0]
		S.r_out += out
		if not one_way:
			S.back += L[1]
			S.r_back += back
		S.most = maxf(S.most, L[0] + L[1])
		if QA.has("all"):
			print("EFFORT3 trip %-7s %6.1f m, %5.1f up, %5.1f down: out %6.1f s (carrier %6.1f), back %6.1f s (carrier %6.1f); start %5.0f stay %5.0f end %5.0f speed %.2f %s" % [why, float(t.len), R[0], R[1], L[0], out, L[1], back, float(t.start), float(t.stay), float(t.end), float(t.speed), str(t.get("good", ""))])
		var climb := maxf(R[0], 0.0 if one_way else R[1])
		if climb > float(steepest.get(why, [0.0])[0]):
			steepest[why] = [climb, t, R[0] >= R[1], out, back, L]
	for why in by:
		var S: Dictionary = by[why]
		print("EFFORT3 %s: %d trips; out %.0f s in all (the carriers' rule: %.0f), back %.0f s (%.0f); sped up %d (fastest %.2f m/s), home after %s %d, stays less than it wishes %d, longest walk out and back %.0f s" % [
			why, S.n, S.out, S.r_out, S.back, S.r_back, S.sped, S.top, str(RealCarry.cfg.others.home_by), S.late, S.cut, S.most])
	for why in steepest:
		var t: Dictionary = steepest[why][1]
		var sums := {"up": [0.0, 0.0], "level": [0.0, 0.0], "down": [0.0, 0.0]}
		var was := {}
		var dt := 0.25
		var now := float(t.start)
		while now < float(t.end):
			var w := Movers.where(t, now)
			if bool(w.seen) and not was.is_empty() and not bool(w.still) and bool(w.back) == bool(was.back):
				var s := absf(float(w.walked) - float(was.walked))
				var d := float(w.y) - float(was.y)
				var k := "level" if absf(d) < 0.05 * maxf(s, 0.001) else "up" if d > 0.0 else "down"
				sums[k][0] += s
				sums[k][1] += dt
			was = w if bool(w.seen) else {}
			now += dt
		print("EFFORT3 steepest %s, %.1f m of climb: out %.1f s (carrier %.1f), back %.1f s (carrier %.1f); drawn %s" % [why, steepest[why][0], steepest[why][5][0], steepest[why][3], steepest[why][5][1], steepest[why][4],
			", ".join(PackedStringArray(sums.keys().map(func(k): return "%s %.2f m/s" % [k, sums[k][0] / sums[k][1]] if sums[k][1] > 0.0 else "%s -" % k)))])
	# the shoppers of the plan
	for tid in LiveFish.towns:
		var T: Dictionary = LiveFish.towns[tid]
		var P: Dictionary = f.live_plan(int(tid))               # (made anew: a save holds the plan of the version that made it)
		var n := 0
		var capped := 0
		var short := 0.0
		var worst := ""
		var wd := 0.0
		for S in P.get("shoppers", []):
			for o in S.get("options", [S]):
				var a = f.live_spot("home:" + str(S.fam), T)
				var b = f.live_spot(str(o.stall), T)
				if a == null or b == null:
					continue
				n += 1
				var real: float = f.way_effort(a, b)
				var timed := float(o.get("eff_walk", o.eff))
				if real > timed + 0.5:
					capped += 1
					short += (real - timed) / sp
					if real - timed > wd:
						wd = real - timed
						worst = "%s -> %s: %.0f effort, timed by %.0f: %.0f s instead of %.0f" % [str(S.fam), str(o.stall), real, timed, timed / sp, real / sp]
		print("EFFORT3 shoppers of town %d: %d families, %d ways to a stall; %d timed by less than their real walk (%.0f s in all)%s" % [int(tid), P.get("shoppers", []).size(), n, capped, short, "; the worst: " + worst if worst != "" else ""])
		# one hillside: the same steps for a shopper (home to stall), a water carrier on that way and a carrier with goods
		var best := []
		for S in P.get("shoppers", []):
			for o in S.get("options", [S]):
				var a = f.live_spot("home:" + str(S.fam), T)
				var b = f.live_spot(str(o.stall), T)
				if a == null or b == null:
					continue
				var p: PackedVector2Array = f.track_way(a, b)
				if p.size() < 2:
					continue
				var R := _rise(p)
				var c := maxf(R[0], R[1])
				if best.is_empty() or c > float(best[0]):
					best = [c, str(S.fam), str(o.stall), a, b, float(o.get("eff_walk", o.eff)), float(o.get("eff_home", o.eff)), R, p]
		if not best.is_empty():
			var t := Movers._trip("people", Movers._fine(best[8]), 8.0, 0.25)
			t.merge(f.walk_heights(t.path, t.cum), true)
			if (Movers as Script).get_script_method_list().any(func(q): return str(q.name) == "climbs"):
				(Movers as Script).call("climbs", t)
			var L := _legs(t)
			print("EFFORT3 one hillside, %s and %s (%.1f m up, %.1f m down): a carrier with goods %.1f s there, %.1f s back; the shopper %.1f and %.1f; a water carrier on that way %.1f and %.1f" % [best[1], best[2], best[7][0], best[7][1],
				float(f.way_effort(best[3], best[4])) / sp, float(f.back_effort(best[3], best[4])) / sp, best[5] / sp, best[6] / sp, L[0], L[1]])
	tree.quit(0)
