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
	_fish()
	TarNet.room = Callable()                                    # (a function of this test must not be held longer than the test itself: Godot aborts on closing)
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
	while s < 68.0 and i < 2000:                                # the game is made five times faster: a piece is left out, and the boat leaves at its hour (try 2)
		s += 0.25
		N.place(t, s < 68.0, (68.0 - s) / 5.0, s, 0.05, 5.0)
		i += 1
	ok("made faster: the net is in when the boat has to leave", not N.busy() and N.hauled)
	for k in 400:
		N.place(t, false, 0.0, 0.0, 0.05)
	ok("and then it is where it should be", not N.behind() and N._off == Vector2.ZERO)
	for turn: float in [0.6, -1.4, 2.0, -2.7]:                  # it comes round in a curve while it still sails (try 2)
		N = TarNet.new()
		var came := Vector3.INF
		var yaw := 0.0
		var speed := 0.0
		var spin := 0.0
		s = -30.0
		while s < 6.0:
			var clock := Transform3D(Basis(Vector3.UP, y + turn), Vector3(100, 0, 50)) if s >= 0.0 else Transform3D(Basis(Vector3.UP, y + turn), Vector3(100, 0, 50) + Basis(Vector3.UP, y + turn).z * s * 1.4)
			var o := N.place(clock, s >= 0.0, 68.0 - s, s, 0.05, 1.0, Vector2(100, 50) if s < 0.0 else Vector2.INF)
			if came != Vector3.INF:
				speed = maxf(speed, came.distance_to(o.origin) / 0.05)
				spin = maxf(spin, rad_to_deg(absf(angle_difference(yaw, atan2(o.basis.z.x, o.basis.z.z)))) / 0.05)
			came = o.origin
			yaw = atan2(o.basis.z.x, o.basis.z.z)
			if s >= 0.0 and s < 0.05:
				ok("turned by %.0f degrees it lies side-on when it is there (%.1f off)" % [rad_to_deg(turn), rad_to_deg(angle_difference(yaw, y))], absf(angle_difference(yaw, y)) < 0.02)
			s += 0.05
		ok("and did not jump (%.1f m/s, %.0f degrees a second)" % [speed, spin], speed < 1.5 and spin < float(B.aim) + 2.0)
	TarNet.room = Callable()


## The fish: none in a crate before the net is in, then more and more, all of them in the end; no drawn fish where a man stands; a full boat's crates out of the men's way.
func _fish() -> void:
	var y := TarNet.side_on(Wind.way().normalized())
	var t := Transform3D(Basis(Vector3.UP, y), Vector3(100, 0, 50))
	TarNet.room = func(_p, _y, _d) -> bool: return true
	var N := TarNet.new()
	ok("a boat without a net fills its crates as it fishes", N.in_crates() == 1.0)
	var was := -1.0
	var grows := true
	var early := false
	var s := 0.0
	while s < 110.0:
		N.place(t, s < 68.0, 68.0 - s, s, 0.05)
		if N.busy() and N.in_crates() > 0.0:
			early = true
		if N.sorted >= 0.0:
			grows = grows and N.in_crates() >= was
			was = N.in_crates()
		s += 0.05
	ok("no fish is in a crate before the net is in", not early)
	ok("then they go into the crates one after the other", grows and was >= 1.0)
	ok("and in the end none lies on the deck", N.sorted < 0.0 and N.in_crates() == 1.0 and N.now() == TarNet.NONE)
	var file: Dictionary = (load("res://kit/props/bigboats/tar_net.res") as Resource).get_meta("net")
	TarCatch.ready(file)
	var A: Array = TarCatch._fish_mesh.surface_get_arrays(0)
	var c: PackedFloat32Array = A[Mesh.ARRAY_CUSTOM0]
	var near := INF
	var hatch := 0
	for i in range(0, c.size(), 4):
		for z in [-2.05, -1.05]:
			near = minf(near, Vector2(c[i] - 0.45, c[i + 2] - z).length())
		if c[i + 2] > -1.65:
			hatch += 1
	ok("the fish come to lie clear of the men's feet (%.2f m) and of the hatch" % near, near > 0.3 and hatch == 0)
	var rail := 0
	for r in TarCatch.rings:
		if float(r[1]) < 1.55 or float(r[0]) < 0.0 or float(r[0]) > float(TarNet.C.last):
			rail += 1
	ok("%d rings, all on the water outside the hull and in its time" % TarCatch.rings.size(), TarCatch.rings.size() > 10 and rail == 0)
	var im: Image = (file.places as Texture2D).get_image()
	var fast := 0.0
	for r in range(1, int(file.moments)):
		for k in int(file.nu) * int(file.nv):
			var a := im.get_pixel(k, r - 1)
			var b := im.get_pixel(k, r)
			fast = maxf(fast, Vector3(b.r - a.r, b.g - a.g, b.b - a.b).length() * float(file.fps))
	ok("no knot of the net moves faster than 4 m a second (%.1f)" % fast, fast < 4.0)
	# try 2 (26 Dec): the bag with the fish in it
	var G: Dictionary = TarNet.cfg.bag
	var quick := 0.0
	var wood := 0
	var apart := 0.0
	var high := 0.0
	for i in 400:
		var tb := lerpf(float(G.from), float(TarNet.C.end) + float(G.lets_go), i / 400.0)
		var m := TarCatch.bag(tb)
		quick = maxf(quick, m.distance_to(TarCatch.bag(tb + 0.05)) / 0.05)
		if m.y < 0.6 and m.x < 1.6 and tb < float(TarNet.C.end) + 2.0:
			wood += 1
		if tb > float(TarNet.C.end) + 1.9:
			apart = maxf(apart, absf(TarCatch._bag(tb, 0).distance_to(TarCatch._bag(tb, 1)) - 2.0 * float(G.apart)))
			high = maxf(high, m.y)
	ok("the bag comes up outside the hull (%d moments in the planks), no faster than 3 m a second (%.1f)" % [wood, quick], wood == 0 and quick < 3.0)
	ok("from the rail on the two men have its neck between them (%.2f m off), and it goes over the rail (%.2f m)" % [apart, high], apart < 0.03 and high > 0.85)
	var big := TarCatch.shape(float(G.from) + 5.0, 1.0, true)
	ok("a tuna fits into it (%.2f x %.2f m)" % [2.0 * big.x, 2.0 * big.y], float(TarNet.cfg.fish.tuna) < 2.0 * big.y and big.x < 0.4)
	ok("full when it comes aboard, slack and gone after the pour", TarCatch.shape(float(TarNet.C.end), 1.0, false).x > 0.2 and TarCatch.shape(float(TarNet.C.last), 1.0, false).x < 0.1 and TarCatch.shape(float(TarNet.C.last) + 4.0, 1.0, false).w >= 1.0)
	ok("the fish run out while its bottom is open", float(TarNet.cfg.fish.spill[0]) >= float(TarNet.C.end) + float(G.opens) - 0.05 and float(TarNet.cfg.fish.spill[1]) <= float(TarNet.C.end) + float(G.lets_go))
	var places: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/big_boats.json")).tartana.rig.load
	var inway := 0
	for i in places.size():
		var q: Array = TarNet.cfg.fish.crates.get(str(i), places[i])
		if float(q[0]) > 0.5 and float(q[2]) < 0.0:
			inway += 1
	ok("no crate of fish stands where the men haul", inway == 0)
	TarCatch.forget()
