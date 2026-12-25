extends SceneTree
## T3-net: the rules of the tartana's net (scripts/tar_net.gd): it begins only if it can be ended in time, stands still on pause, and what the men's hands do fits.
##   godot --headless --path godot -s tests/tar_net_test.gd

var n := 0
var bad := 0

func ok(what: String, yes: bool) -> void:
	n += 1
	if not yes:
		bad += 1
		print("FAILED: ", what)


func _init() -> void:
	TarNet.ready()
	var C := TarNet.C
	for left: float in [10.0, 40.0, 52.0, 55.0, 58.0, 62.0, 66.0, 75.0, 90.0]:
		var N := TarNet.new()
		var t := 0.0
		var most := 0.0
		var began := false
		var done := -1.0
		while t < left:
			var was := N.at
			N.go(left - t, 0.05)
			if N.busy():
				began = true
				if was > TarNet.NONE:
					most = maxf(most, (N.at - was) / 0.05)
			elif began and done < 0.0:
				done = t
				break
			t += 0.05
		ok("%d s: it is over before the boat turns" % left, not began or (done > 0.0 and done <= left - float(TarNet.cfg.when.spare) + 0.2))
		ok("%d s: with 62 s and more there is a net, with 40 and less there is none" % left, began if left >= 62.0 else (not began if left <= 40.0 else true))
		ok("%d s: nothing is hurried" % left, most <= maxf(float(TarNet.cfg.when.fastest), (float(C.back) - float(C.drift)) / float(TarNet.cfg.when.least_drift)) + 0.01)
	# the two men walk there and back: the steps are done before the work begins, and before they are drawn at tiller and ropes again
	var W: Dictionary = TarNet.cfg.when
	var made: Dictionary = (load("res://kit/props/bigboats/crew.res") as Resource).get_meta("crew").boats.tartana.get("ways", {})
	for k in 2:
		for q in 2:
			var n: String = TarNet.WAYS[k][q]
			ok("%s is as long as the data say" % n, made.has(n) and absf(float(made[n].length) - float(W.ways[k][q])) < 0.01)
		var from := -TarNet.TO_NET - float(W.first)
		ok("man %d is at his place as it begins" % k, TarNet.man(k, from + 0.01)[0] == TarNet.WAYS[k][0] and float(TarNet.man(k, from + 0.01)[1]) < 0.05)
		var seen := []
		var t := from
		while t < float(C.last) + float(W.home):
			var m := TarNet.man(k, t)
			if seen.is_empty() or seen[-1][0] != m[0]:
				if not seen.is_empty() and made.has(seen[-1][0]):
					ok("man %d walks %s to its end" % [k, seen[-1][0]], float(seen[-1][1]) > float(made[seen[-1][0]].length) - 0.1)
				seen.append([m[0], 0.0])
			seen[-1][1] = float(m[1])
			t += 0.05
		ok("man %d goes, works, and is back at the end" % k, seen[0][0] == TarNet.WAYS[k][0] and seen[-2][0] == TarNet.WAYS[k][1] and seen[-1][0] == ["tiller", "rope"][k])
	var F := TarNet.new()
	F.go(80.0, 0.05)
	F.at = float(C.last) - 0.01
	F.go(20.0, 0.05)
	ok("the net is in: the boat need not wait any more, but the men still walk", not F.busy() and F.away() and F.remains() == 0.0 and F.hauled)
	var P := TarNet.new()
	P.go(80.0, 0.05)
	P.go(80.0, 0.05)
	var a := P.at
	P.go(80.0, 0.0)
	ok("on pause it stands still", P.at == a)
	var Q := TarNet.new()
	Q.go(80.0, 0.05, false)
	ok("no room, no net", not Q.busy())
	for k in 2:                                                 # from one clip to the next only where the two join
		var was: Array = TarNet.man(k, -3.0)
		var t := -3.0
		while t < float(C.last):
			t += 0.01
			var w := TarNet.man(k, t)
			if w[0] != was[0]:
				var joins := {"net_rest": [0.0, 5.0], "to_net": [0.0, 1.5], "net": [0.0, 2.25], "from_net": [0.0, 1.5]}
				if w[0] == "net" or was[0] == "net":
					var x: float = w[1] if w[0] == "net" else was[1]
					ok("man %d at %.2f s: %s to %s where a round begins (%.2f)" % [k, t, was[0], w[0], x], minf(x, 2.25 - x) < 0.04)
			was = w
	_boat()
	print("%d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)


## Where the boat lies: side-on, its port side to the wind; a slow drift down the wind; no jump at either end; in time; the same after a load.
func _boat() -> void:
	var W := Wind.way().normalized()
	var y := TarNet.side_on(W)
	ok("side-on: its port side looks to where the wind comes from", Vector2(cos(y), -sin(y)).distance_to(-W) < 0.001)
	var B: Dictionary = TarNet.cfg.boat
	TarNet.room = func(_p, _y, _d) -> bool: return true
	var all := {}
	for from in [0.0, 34.0]:                                    # seen from its arrival on, and first seen in the middle (a load)
		var N := TarNet.new()
		var t := Transform3D(Basis(Vector3.UP, y + 2.4), Vector3(100, 0, 50))
		var was := t
		var step := 0.0
		var spin := 0.0
		var far := 0.0
		var s: float = from
		var tight := INF
		while s < 110.0:
			var out := N.place(t, s < 68.0, 68.0 - s, s, 0.05)
			if s > from:
				step = maxf(step, was.origin.distance_to(out.origin))
				spin = maxf(spin, rad_to_deg(was.basis.z.angle_to(out.basis.z)))
			far = maxf(far, out.origin.distance_to(t.origin))
			if N.at > float(TarNet.C.drift) and N.at < float(TarNet.C.back):
				tight = minf(tight, rad_to_deg(absf(angle_difference(atan2(out.basis.z.x, out.basis.z.z), y))))
			if absf(s - 50.0) < 0.02:
				all[from] = [N.at, out.origin]
			if s >= 68.0 and s < 68.05:
				ok("from %d s: the net is in when it turns for home" % from, not N.busy())
			was = out
			s += 0.05
		ok("from %d s: it never moves faster than a slow boat (%.2f m/s)" % [from, step / 0.05], step / 0.05 < 0.8)
		ok("from %d s: it turns no faster than it may (%.1f degrees a second)" % [from, spin / 0.05], spin / 0.05 < float(B.aim) + 2.5)
		ok("from %d s: the wind takes it no further than it may (%.1f m)" % [from, far], far <= float(B.most) + 0.05 and far > 1.0)
		ok("from %d s: with tight lines it lies side-on (%.0f degrees off)" % [from, tight], from > 0.0 or tight < float(B.near) + float(B.sway) + 0.5)
		ok("from %d s: afterwards it is on its course again" % from, was.origin.distance_to(t.origin) < 0.01 and rad_to_deg(was.basis.z.angle_to(t.basis.z)) < 0.01 and not N.behind())
	ok("loaded in the middle it is at the same work (%.1f and %.1f s)" % [all[0.0][0], all[34.0][0]], absf(all[0.0][0] - all[34.0][0]) < 0.6)
	ok("and in the same place (%.2f m)" % (all[0.0][1] as Vector3).distance_to(all[34.0][1]), (all[0.0][1] as Vector3).distance_to(all[34.0][1]) < 0.5)
	TarNet.room = func(_p, _y, d: float) -> bool: return d < 1.0
	var N := TarNet.new()
	var t := Transform3D(Basis(Vector3.UP, y), Vector3(100, 0, 50))
	for i in 1200:
		N.place(t, true, 68.0 - i * 0.05, i * 0.05, 0.05)
		if i == 700:
			ok("little room: a net, but no drift", N.busy() and N._drifted == 0.0)
	TarNet.room = func(_p, _y, _d) -> bool: return false
	N = TarNet.new()
	ok("no room: no net, and it lies as the day has it", N.place(t, true, 68.0, 0.0, 0.05) == t and not N.busy())
	TarNet.room = func(_p, _y, _d) -> bool: return true
	N = TarNet.new()
	var s := 0.0
	while s < 30.0:
		N.place(t, true, 68.0 - s, s, 0.05)
		s += 0.05
	var i := 0
	while N.busy() and i < 2000:                                # the game is made five times faster: the boat waits for its net
		s += 0.25
		N.place(t, s < 68.0, (68.0 - s) / 5.0, s, 0.05)
		if s > 70.0 and i % 200 == 0:
			ok("made faster: it waits until the net is in", N.behind())
		i += 1
	ok("made faster: the net is in %.0f real seconds later" % (i * 0.05), i * 0.05 < 34.0)
	for k in 400:
		N.place(t, false, 0.0, 0.0, 0.05)
	ok("and then it is where it should be", not N.behind() and N._off == Vector2.ZERO)
	TarNet.room = Callable()
