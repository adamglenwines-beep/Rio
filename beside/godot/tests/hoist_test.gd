extends SceneTree
## T3-hoist (27 Dec 2026): the rules of the leudo's hoist (scripts/hoist.gd): the lifts are over before the boat has to go, the loads add up, the ring
## goes from hand to hand without a jump, and nothing goes through the hatch, the pier, a load that stands or a man.
##   godot --headless --path godot -s tests/hoist_test.gd [-- --say]

var checks := 0
var failed := 0

func ok(yes: bool, what: String) -> void:
	checks += 1
	if not yes:
		failed += 1
		print("  FAILED: " + what)


func _init() -> void:
	Hoist.ready()
	var C := Hoist.cfg
	var say := OS.get_cmdline_user_args().has("--say")
	# the load
	ok(Hoist.groups({}).is_empty() and Hoist.groups({"wine": 0}).is_empty(), "nothing aboard: no groups")
	for u in [[1, 1], [10, 1], [11, 2], [20, 2], [30, 3], [40, 4], [90, 4]]:
		ok(Hoist.groups({"wine": u[0]}).size() == u[1], "%d units make %d groups" % u)
	var two := Hoist.groups({"wine": 30, "stone": 5, "salt": 5}).map(func(g): return g.good)
	ok(two.size() == 4 and two.count("wine") == 2 and two.has("stone") and two.has("salt"), "each kind aboard has a group: %s" % [two])
	Cargo.ready()
	for g in Cargo.cfg.goods:
		ok(C.goods.has(str(Cargo.cfg.goods[g].prop)), "%s has a way to be stowed" % g)
	for p in C.goods:
		var b: Array = C.goods[p].box
		ok(b[0] <= 0.5 and b[2] <= 0.47 and b[1] <= float(C.ring) - 0.15, "%s fits its board and under the ring" % p)
	# how many lifts
	for e in [[63.0, 4], [21.0, 1], [17.0, 0], [12.6, 0], [35.0, 2], [48.5, 3], [500.0, 4]]:
		ok(Hoist.fits(e[0]) == e[1], "%.1f s: %d lifts (%d)" % [e[0], e[1], Hoist.fits(e[0])])
	for stay in [10.0, 21.0, 42.0, 63.0]:
		for off in 5:
			for on in 5:
				var P := Hoist.plan(stay, off, on)
				ok(P.whole <= stay and P.off <= off and P.on <= on and P.row <= 4, "%s s, %d off, %d on: over in time" % [stay, off, on])
				if P.parts.is_empty():
					continue
				var was := Hoist.at(P, 0.0)
				ok(was.done == 0 and was.k == (0 if P.off > 0 else P.on - 1), "it begins with nothing done")
				var t := 0.0
				while t < stay:
					t += 0.05
					var W := Hoist.at(P, t)
					if W.part == was.part and W.done < was.done:
						ok(false, "a lift is undone at %.1f of %s, %d, %d" % [t, stay, off, on])
					was = W
				ok(was.done == P.parts[-1].n and was.part == P.parts.size() - 1, "all lifts are over in the end (%s s, %d off, %d on)" % [stay, off, on])
	# one lift after the other, to either side
	for side in [1.0, -1.0]:
		var block := Vector3(C.block[0] * side, C.block[1], C.block[2])
		for n in [4, 2, 1]:
			for k in n:
				_lift(block, side, n, k, say)
	# where the row fits
	var long := func(_p): return true
	var short := func(p): return absf(p.y - 1.0) < 2.4 and absf(p.x) < 9.0
	ok(is_equal_approx(Hoist.fit(4, 3.95, long), 0.0), "a long quay: right under the block")
	ok(Hoist.fit(4, 6.0, long) == INF and Hoist.fit(1, 1.0, long) == INF, "too far off, too near: no hoist")
	ok(Hoist.fit(4, 3.95, short) == INF, "four loads do not fit on a short end")
	var s1 := Hoist.fit(2, -3.95, short)
	ok(s1 != INF and absf(Hoist.row(0, 2, -1.0, s1) - 1.0) < 2.0, "two do, further aft: %s" % s1)
	# the men
	for k in 4:
		var a := Hoist.mate_place(k)
		var ringed := a * Vector3(0, 1.12, float(C.behind))
		ok(ringed.distance_to(Vector3(C.aboard[k][0], float(C.hatch) + 1.12, C.aboard[k][1])) < 0.001, "the mate stands right for group %d" % k)
		if k < 3:
			ok(Hoist.mate_walks(k, 0.0).is_equal_approx(a), "his step begins where he stood (%d)" % k)
			var e := Hoist.mate_walks(k, 1.5)
			ok((e * Vector3(float(C.apart), 0, 0)).distance_to(Hoist.mate_place(k + 1).origin) < 0.01, "and ends at the next group (%d)" % k)
	for L in [[Hoist.hand(false, false), "hand"], [Hoist.hand_before(), "before"], [Hoist.hand_after(), "after"]]:
		for i in range(1, (L[0] as Array).size()):
			ok(float(L[0][i][0]) >= float(L[0][i - 1][0]), "%s: one after the other" % L[1])
	# he walks ashore and back: in time for his work, no quicker than somebody in a hurry, and he is aboard when the boat goes
	for side: float in [1.0, -1.0]:
		var D := Hoist.deck_way(side)
		ok(D[0].is_equal_approx(Hoist.v3(C.walk.deck[0])) and signf(D[-1].x) == side, "his way over the deck ends on the pier's side")
		var way := Hoist.metres(D)
		var last_at: Vector3 = Hoist.along(D, 0.0).at
		for i in range(1, 201):
			var at: Vector3 = Hoist.along(D, way * i / 200.0).at
			ok(at.distance_to(last_at) < way / 200.0 * 3.0 + 0.12, "%.1f m along the deck: no jump (%.2f m)" % [way * i / 200.0, at.distance_to(last_at)])
			last_at = at
	for stay in [43.2, 63.0, 72.0, 144.0, 216.0]:
		for off in 4:
			for on in 4:
				for came in [true, false]:
					var P := Hoist.plan(stay, off, on)
					if P.parts.is_empty():
						continue
					for m in [[6.0, 6.0], [7.5, 11.0], [11.0, 7.5]]:
						var Q: Dictionary = P.duplicate(true)
						var w0 := Hoist.wanted(Q)
						var W := Hoist.walks(Q, stay, came, m)
						var lead: float = Q.whole - P.whole
						var said := "%s s, %d off, %d on, %s" % [stay, off, on, m]
						ok(Q.whole <= stay + 0.001 and lead >= 0.0, said + ": the show is over in time (%.1f)" % Q.whole)
						ok(W["in"][1] <= w0[0] + lead + 0.001, said + ": he is there when he is wanted")
						ok(W.out[0] >= w0[1] + lead - 0.001 and W.out[1] == stay, said + ": he goes when his work is done")
						ok(not came or m[0] / W["in"][1] < 2.4, said + ": he does not run there (%.1f m/s)" % (m[0] / maxf(0.01, W["in"][1])))
						ok(m[1] / (stay - W.out[0]) < 2.4, said + ": he does not run back (%.1f m/s)" % (m[1] / (stay - W.out[0])))
	# the morning: nobody and nothing moves before the men are at work, and the first boat (away after 72 s) still takes all four lifts
	var opens := (float(C.day[0]) - 6.0) / 14.0 * 0.88 * 720.0
	var P := Hoist.plan(72.0, 0, 4, opens)
	ok(int(P.on) == 4 and float(P.parts[0].from) == opens and float(P.whole) <= 72.0, "72 s from the day's beginning: 4 lifts from %.1f s on, over at %.1f" % [opens, P.whole])
	ok(int(Hoist.plan(60.0, 0, 4, opens).on) == 3, "60 s: three")
	for t in [-1.0, 0.0, opens - 0.1]:
		var B := Hoist.at(P, t)
		ok(B.done == 0 and B.phase == "after" and B.k == 3, "at %.1f s nothing has been lifted" % t)
	var hung := {}
	var was := 0
	for i in int(P.whole * 20.0) + 40:
		var B := Hoist.at(P, i / 20.0)
		if B.phase == "lift":
			hung[B.k] = true
		ok(B.done == was or (B.done == was + 1 and hung.has(4 - B.done)), "each load hangs on the hoist before it is aboard (%.2f s)" % (i / 20.0))
		was = B.done
	ok(was == 4, "all four aboard")
	# the ways up from below deck
	var v := float(C.walk.speed)
	for kind in C.up:
		if not C.up[kind] is Dictionary:
			continue
		for post in C.up[kind]:
			for side in [1.0, -1.0]:
				var way := Hoist.up_way(kind, post, side)
				var before: Vector3 = Hoist.along(way, 0.0).at
				ok(before.y < float(C.mouth[kind].hole[1]) - 1.72, "%s, %s: below deck he is out of sight" % [kind, post])
				for i in range(1, 201):
					var at: Vector3 = Hoist.along(way, Hoist.metres(way) * i / 200.0).at
					ok(at.distance_to(before) < Hoist.metres(way) / 200.0 * 3.0 + 0.12, "%s, %s: no jump on his way up" % [kind, post])
					before = at
				if post != "plank":
					ok(float(C.up.opens) + (1.0 if post == "hatch" else 2.0) * float(C.up.gap) + Hoist.metres(way) / v < opens + 2.0, "%s, %s: he is at his place when the work begins" % [kind, post])
	print("hoist_test: %d checks, %d failed" % [checks, failed])
	quit(1 if failed else 0)


func _lift(block: Vector3, side: float, n: int, k: int, say: bool) -> void:
	var C := Hoist.cfg
	var A: Array = C.aboard
	var name := "%s, lift %d of %d" % ["port" if side > 0 else "starboard", k + 1, n]
	var top := float(C.hatch) + Hoist.LO
	var pier := 1.2
	var x := (3.95 + float(C["in"])) * side
	var from := Vector3(A[k][0], top, A[k][1])
	var to := Vector3(x, pier + Hoist.LO, Hoist.row(k, n, side, 0.0))
	var kn := mini(k + 1, n - 1)
	var next := Vector3(A[kn][0], top, A[kn][1])
	var M := Hoist.marks(block, from, to)
	ok(M.high > C.haul[0] and M.high < C.haul[1] and M.low > C.lower[0] and M.low < C.lower[1], name + ": the marks lie in the hauling and the lowering")
	ok(M.low - 1.0 >= float(C.cross[1]) - 0.01, name + ": it is across before he takes hold of it (%.2f, %.2f)" % [M.low - 1.0, C.cross[1]])
	for track in [Hoist.mate(M, true), Hoist.guide(M, true), Hoist.hand(k == 0, k == n - 1)]:
		for i in range(1, track.size()):
			ok(float(track[i][0]) >= float(track[i - 1][0]) - 0.001, name + ": his movements follow each other: %s" % [track[i]])
		ok(float(track[-1][0]) + (Hoist.LONG[track[-1][1]] / maxf(0.01, track[-1][3]) if track[-1][1] in ["step", "leave", "from_haul"] else 0.0) <= float(C.long) + 0.01, name + ": done in time: %s" % [track[-1]])
	var u := 0.0
	var was := Hoist.ring(0.0, block, from, to, next)
	ok(was.ring.distance_to(from) < 0.001, name + ": it begins over its group")
	var fast := 0.0
	var least_rail := 9.0
	var least_man := 9.0
	var least_deck := 9.0
	while u < float(C.long):
		u += 0.05
		var W := Hoist.ring(u, block, from, to, next)
		var r: Vector3 = W.ring
		fast = maxf(fast, r.distance_to(was.ring) / 0.05 * (1.0 if W.loaded else 0.45))
		ok(absf(r.distance_to(block) - W.rope) < 0.01 or false, name + ": the rope is tight at %.2f" % u)
		was = W
		var foot := r.y - float(C.ring) if W.loaded else r.y - 0.15     # the board's underside, or the empty hook
		var off := absf(r.x)
		if off > 2.2 and off < 4.5:
			least_rail = minf(least_rail, foot - (pier if off > 3.4 else 1.15))
		if W.loaded and off < 2.2 and W.over > 0.02:
			for q in range(k + 1, n):                                # the loads that still stand on the hatch
				if absf(A[q][0] - r.x) < 0.95 and absf(A[q][1] - r.z) < 0.95:
					least_deck = minf(least_deck, foot - (float(C.hatch) + 0.95))
		if W.loaded and u > M.high + 1.0 and u < M.low - 1.0:         # nobody within reach of it while it flies
			var mate: Vector3 = Hoist.mate_place(k).origin
			var gap := maxf(absf(mate.x - r.x) - 0.49, absf(mate.z - r.z) - 0.47)
			if foot < float(C.hatch) + 1.75:
				least_man = minf(least_man, gap)
	ok(fast < 1.8, name + ": a load never faster than 1.8 m/s, the empty hook than 4 (%.2f)" % fast)
	ok(least_rail > 0.75, name + ": over the rail and the pier's edge with room (%.2f)" % least_rail)
	ok(least_deck > 0.1, name + ": over the loads that still stand (%.2f)" % least_deck)
	ok(least_man > 0.02, name + ": past the mate (%.2f)" % least_man)
	ok(was.ring.distance_to(next) < 0.02, name + ": the empty hook ends over the next group (%.2f)" % was.ring.distance_to(next))
	var down := Hoist.ring(float(C.lower[1]), block, from, to, next)
	ok(down.ring.distance_to(to) < 0.01, name + ": it is set down in its place")
	if say:
		print("%s: high %.2f low %.2f; fastest %.2f m/s; over the rail %.2f, over loads %.2f, from the mate %.2f" % [name, M.high, M.low, fast, least_rail, least_deck, least_man])
