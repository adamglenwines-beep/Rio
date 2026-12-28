extends SceneTree
## Live goods L1 (v1.218): arrows you can read. The day's trips from the maker (to a store house, or straight
## to a stall), the store to a workshop, lines joining like streams, and two ways side by side on one lane.
##   godot --headless --path godot -s tests/live_arrows_test.gd

const T := preload("res://scripts/trades.gd")
const H := preload("res://scripts/households.gd")

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func lane(x0: float, x1: float) -> Dictionary:
	var pts := []
	var ys := []
	for i in int(absf(x1 - x0)) + 1:
		pts.append(Vector2(x0 + i, 0.0))
		ys.append(0.0)
	return {"pts": pts, "ys": ys}


func house(id: String, x: float, function := "home") -> Dictionary:
	return {"id": id, "at": Vector2(x, 4.0), "y": 0.0, "home_floors": 1, "function": function, "near": {"lemons": 5.0}}


func svc(kind: String, x: float) -> Dictionary:
	return {"kind": kind, "at": Vector2(x, -3.0), "y": 0.0}


func trips(w: Dictionary, good: String) -> Array:
	return (w.get("trips", []) as Array).filter(func(t): return str(t.good) == good)


func _init() -> void:
	T.ready()
	H.ready()
	Market.ready()
	Track.ready()
	var hh = H.new()
	# 1. no store house in reach: the catch goes from the fishing house straight to the stall; the trip starts
	#    at the house that made it, not at the seller's home
	var town := {"lanes": [lane(0, 300)], "houses": [house("fisher", 10, "fishing"), house("seller", 60), house("c", 70)], "services": [svc("fish_stall", 62)]}
	var w: Dictionary = T.work(town, hh)
	var tr := trips(w, "fish")
	ok(tr.size() == 1 and str(tr[0].id) == "fisher" and int(tr[0].get("stall", -1)) == 0 and not tr[0].has("store"), "maker straight to stall: one trip from the fishing house to the stall (%s)" % str(tr))
	ok(not tr.is_empty() and int(tr[0].n) > 0 and int(tr[0].n) == int(w.stalls[0].stock) - int(w.stalls[0].get("from_store", 0)), "it carries what the stall got from the house (%s)" % str(tr))
	ok(str(w.stalls[0].seller) == "seller", "the seller is another house (%s)" % str(w.stalls[0].seller))
	# 2. a store house in reach: the trip goes to the store house, and the store passes it on
	town.services = [svc("fish_stall", 62), svc("store_house", 30)]
	w = T.work(town, hh)
	tr = trips(w, "fish")
	ok(tr.size() == 1 and str(tr[0].id) == "fisher" and int(tr[0].get("store", -1)) == 1, "maker to store: the trip goes to the store house (%s)" % str(tr))
	ok(not w.stores.is_empty() and int(w.stores[0].gave.get("fish/0", 0)) == int(tr[0].n), "the store passes the same fish to the stall (%s)" % str(w.stores[0].gave))
	# 3. three fishing houses: three trips, one each
	town.houses = [house("f1", 5, "fishing"), house("f2", 12, "fishing"), house("f3", 19, "fishing"), house("seller", 60), house("c", 70)]
	w = T.work(town, hh)
	tr = trips(w, "fish")
	ok(tr.size() == 3 and tr.all(func(t): return int(t.get("store", -1)) == 1), "three makers, three trips to the store (%s)" % str(tr))
	# 4. workshop inputs: from the store to each workshop, what it used
	var ins := Track.input_hauls(Vector2(30, 0), [{"at": Vector2(80, 0), "used": 4}, {"at": Vector2(90, 0), "used": 0}], func(a, b): return PackedVector2Array([a, b]))
	ok(ins.size() == 1 and int(ins[0].n) == 4 and (ins[0].path as PackedVector2Array)[0] == Vector2(30, 0) and (ins[0].path as PackedVector2Array)[-1] == Vector2(80, 0), "workshop inputs: one line from the store to the potter that used clay (%s)" % str(ins))

	# 5. three lines joining: each runs along its own lane, then all along one to the store; one thicker flow there
	var S := Vector2(100, 0)
	var J := Vector2(60, 0)
	var lines := [
		{"path": PackedVector2Array([Vector2(0, 0), Vector2(30, 0), J, S]), "n": 5},
		{"path": PackedVector2Array([Vector2(40, 30), Vector2(50, 10), J, S]), "n": 5},
		{"path": PackedVector2Array([Vector2(40, -30), Vector2(50, -10), J, S]), "n": 5}]
	var fl := Track.flows(lines)
	var shared := fl.filter(func(f): return (f.a as Vector2) == J and (f.b as Vector2) == S)
	ok(shared.size() == 1 and int(shared[0].k) == 3 and int(shared[0].n) == 15, "three lines meet and become one flow to the store (%s)" % str(shared))
	ok(fl.size() == 7, "and the six stretches before the join stay one each (%d)" % fl.size())
	ok(Track.width_of(15) > Track.width_of(5), "the joined flow is thicker (%.2f > %.2f)" % [Track.width_of(15), Track.width_of(5)])
	var rib := Track.ribbons(fl)
	var joined := true
	for r in rib:                                             # at the join, the arriving ribbons end where the joined one starts, on the same side
		if (r.b as Vector2) == J:
			var out: Dictionary = rib.filter(func(o): return (o.a as Vector2) == J)[0]
			joined = joined and (r.p2 as Vector2).distance_to(out.p1) < 1.2 and (r.p3 as Vector2).distance_to(out.p0) < 1.2
	ok(joined, "the streams join the river without a gap")
	var hd := Track.heads(lines, rib)
	ok(hd.size() == 1 and (hd[0].at as Vector2) == S, "one large head where the three arrive, not three (%d)" % hd.size())
	var ch := Track.chevrons(rib)
	var on_shared := ch.filter(func(c): return (c.at as Vector2).x > J.x + 0.1 and absf((c.at as Vector2).y) < 1.5)
	ok(on_shared.size() >= 10 and on_shared.size() <= ceili((S.x - J.x) / float(Track.cfg.chevron_every)) + 1, "one row of chevrons along the joined stretch, not three (%d)" % on_shared.size())
	ok(ch.all(func(c): return (c.dir as Vector2).dot(Vector2(1, 0)) > -0.5 or (c.at as Vector2).x < J.x), "the chevrons point the way the goods go")
	ok(float(Track.cfg.head_wide) * 2.0 > Track.width_of(15) * 2.5, "the head is much wider than the line (%.2f m against %.2f m)" % [float(Track.cfg.head_wide) * 2.0, Track.width_of(15)])

	# 6. two ways on one lane, round a bend: side by side, each to the left of its own way, both inside 3 m
	var there := PackedVector2Array([Vector2(0, 0), Vector2(40, 0), Vector2(40, 40), Vector2(80, 50)])
	var back := there.duplicate()
	back.reverse()
	var both := Track.flows([{"path": there, "n": 9}, {"path": back, "n": 30}])
	ok(both.size() == 6, "two ways are two flows on each stretch (%d)" % both.size())
	var r2 := Track.ribbons(both)
	var inside := true
	var apart := true
	var leftward := true
	for r in r2:
		var d: Vector2 = r.dir
		var left := Vector2(d.y, -d.x)
		var a: Vector2 = r.a
		var b: Vector2 = r.b
		for p in [r.p0, r.p1, r.p2, r.p3]:
			var pp: Vector2 = p
			var along := clampf((pp - a).dot(d), 0.0, a.distance_to(b))
			var dist := pp.distance_to(a + d * along)
			inside = inside and dist <= 1.5 + 0.35          # on a bend the mitred corner sits a little further out
		leftward = leftward and ((r.mid as Vector2) - (a + b) * 0.5).dot(left) > 0.0
		for o in r2:                                          # the other way on the same stretch is on the other side, with no overlap
			if (o.a as Vector2) == b and (o.b as Vector2) == a:
				apart = apart and ((o.mid as Vector2) - (r.mid as Vector2)).length() >= float(r.w) * 0.5 + float(o.w) * 0.5
	ok(leftward, "each way keeps to the left of its own direction")
	ok(apart, "the two ways sit side by side, not on top of each other")
	ok(inside, "both stay inside the 3 m lane, round the bend too")
	ok(Track.width_of(1000) * 2.0 + float(Track.cfg.width.gap) + 2.0 * (float(Track.cfg.edge) + float(Track.cfg.pale)) <= 3.0, "even the widest two fit in a 3 m lane with their edges")
	ok(float(Track.cfg.width.gap) > 2.0 * (float(Track.cfg.edge) + float(Track.cfg.pale)), "with a clear gap between the two ways")
	# 6b. a quick, a slow and a very slow trip (effort = metres + climb), and a joined stretch takes their weighted average
	var flat := PackedVector2Array([Vector2(0, 0), Vector2(80, 0)])
	var e_quick := Track.effort_of(flat, PackedFloat32Array([0.0, 0.0]))
	var e_slow := Track.effort_of(flat, PackedFloat32Array([0.0, 8.0]))
	var e_very := Track.effort_of(PackedVector2Array([Vector2(0, 0), Vector2(200, 0)]), PackedFloat32Array([0.0, 2.0]))
	ok(Track.pace_of(e_quick) == "quick" and Track.pace_of(e_slow) == "slow" and Track.pace_of(e_very) == "very_slow", "quick %.0f, slow %.0f (with a climb), very slow %.0f: %s, %s, %s" % [e_quick, e_slow, e_very, Track.pace_of(e_quick), Track.pace_of(e_slow), Track.pace_of(e_very)])
	var mix := Track.flows([{"path": flat, "n": 3, "effort": 100.0}, {"path": flat, "n": 1, "effort": 300.0}])
	ok(mix.size() == 1 and absf(float(mix[0].effort) - 150.0) < 0.01 and str(mix[0].pace) == "slow", "a joined stretch: (3 x 100 + 1 x 300) / 4 = 150, slow (%s)" % str(mix))
	var own := Track.flows([{"path": PackedVector2Array([Vector2(0, 5), Vector2(10, 5)]), "n": 3, "effort": 300.0}])
	ok(str(own[0].pace) == "very_slow", "a maker's own line keeps its own colour")
	ok(Track.trip_words("Fish", "the store house", 150.0, 0.4) == "Fish to the store house: slow, a long walk with steps", "the card says it in words: " + Track.trip_words("Fish", "the store house", 150.0, 0.4))
	# 7. no numbers on arrows, green, and pictures
	var g: Array = Track.cfg.colours.quick
	var y: Array = Track.cfg.colours.slow
	var rd: Array = Track.cfg.colours.very_slow
	ok(g[1] > g[0] and g[1] > g[2] and y[0] > 0.8 and y[1] > 0.7 and y[2] < 0.4 and rd[0] > rd[1] * 2.0, "green quick, yellow slow, red very slow")
	ok(str(Track.icon_of("fish")) == "fish" and str(Track.icon_of("salted_fish")) == "salted_fish", "fish and salted fish have their own pictures")
	_net()
	_mends()
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)


## X4 (25 Dec 2026): ways that nearly match become one line.
func _net() -> void:
	var C: Dictionary = Track.cfg.clear.net
	var near := float(C.near)
	var goods := func(N: Dictionary, x: float, along := Vector2(1, 0)) -> Array:   # the goods on every stretch across this x, that way
		return (N.links as Dictionary).keys().filter(func(k): return (N.at[k.x].x - x) * (N.at[k.y].x - x) < 0.0 and (N.at[k.y] - N.at[k.x]).dot(along) > 0.0).map(func(k): return int(N.links[k].n))
	# two trips along one lane, 1.2 m apart: one stretch that carries both
	var one := {"path": PackedVector2Array([Vector2(0, 0), Vector2(40, 0)]), "n": 9, "effort": 40.0}
	var two := {"path": PackedVector2Array([Vector2(-6, 14), Vector2(6, 1.2), Vector2(30, 1.2), Vector2(38, 12)]), "n": 4, "effort": 80.0}
	var N := Track.net([one, two], C)
	ok(goods.call(N, 18.0) == [13], "two trips along one lane become one stretch with the goods of both (%s)" % str(goods.call(N, 18.0)))
	ok(goods.call(N, 2.0).size() == 2 and goods.call(N, 36.1).size() == 2, "and lie apart before they meet and after they part (%s, %s)" % [str(goods.call(N, 2.0)), str(goods.call(N, 36.1))])
	ok((N.ways as Array).size() == 2, "both trips are still there")
	var mid: Array = (N.links as Dictionary).keys().filter(func(k): return (N.at[k.x].x - 18.0) * (N.at[k.y].x - 18.0) < 0.0)
	ok(absf(float(N.links[mid[0]].effort) - (9 * 40.0 + 4 * 80.0) / 13.0) < 0.01, "a shared stretch takes the average of its trips, by how much each carries")
	for w in N.ways:                                          # where each trip starts and ends it stays
		var t: Dictionary = [one, two][w.trip]
		ok(N.at[w.i[0]].distance_to(t.path[0]) < 0.01 and N.at[w.i[-1]].distance_to(t.path[-1]) < 0.01, "a trip still starts and ends at its own places")
	# the same with more trips than fingers: still one line
	var many := []
	for i in 6:
		many.append({"path": PackedVector2Array([Vector2(0, 0.25 * i), Vector2(40, 0.25 * (5 - i))]), "n": 2, "effort": 40.0})
	N = Track.net(many, C)
	ok(goods.call(N, 20.1) == [12], "six trips that nearly match are one line (%s)" % str(goods.call(N, 20.1)))
	# further apart than `near`: two lines
	N = Track.net([one, {"path": PackedVector2Array([Vector2(0, near + 0.4), Vector2(40, near + 0.4)]), "n": 4, "effort": 40.0}], C)
	ok(goods.call(N, 20.1).size() == 2, "two ways %.1f m apart stay two lines" % (near + 0.4))
	# two directions on one lane: the same points, so that they lie side by side; one alone keeps to the middle
	var back: PackedVector2Array = two.path.duplicate()
	back.reverse()
	N = Track.net([one, {"path": back, "n": 4, "effort": 80.0}], C)
	ok(goods.call(N, 18.0) == [9] and goods.call(N, 18.0, Vector2(-1, 0)) == [4], "two directions on one lane are two stretches, each with its own goods")
	var side := Track.aside(N.links, int(Track.cfg.clear.aside_times))
	var both := true
	var alone := true
	var softly := true
	for k: Vector2i in N.links:
		var x: float = (N.at[k.x].x + N.at[k.y].x) * 0.5
		if (N.links as Dictionary).has(Vector2i(k.y, k.x)) and x > 14.0 and x < 24.0:
			both = both and float(side[k]) > 0.95
		if N.at[k.x].y > 9.0:
			alone = alone and float(side[k]) < 0.05
		for l: Vector2i in N.links:
			if l.x == k.y and l.y != k.x and (N.at[k.y] - N.at[k.x]).normalized().dot((N.at[l.y] - N.at[l.x]).normalized()) > 0.9:
				softly = softly and absf(float(side[k]) - float(side[l])) < 0.45
	ok(both, "where goods go both ways each lies to its own side")
	ok(alone, "one way alone keeps to the middle")
	ok(softly, "and there is no jump from the one to the other")
	# a crossing does not join, straight or slanting
	for cross in [PackedVector2Array([Vector2(20, -15), Vector2(20, 15)]), PackedVector2Array([Vector2(8, -15), Vector2(32, 15)])]:
		N = Track.net([one, {"path": cross, "n": 4, "effort": 30.0}], C)
		var straight := true
		for q in N.at:
			straight = straight and (absf(q.y) < 0.05 or absf((q - cross[0]).cross((cross[1] - cross[0]).normalized())) < 0.05)
		ok(straight and N.links.values().all(func(l): return int(l.n) != 13), "a way that only crosses keeps to itself, and neither bends (%s)" % str(cross))
	# no step longer than two points' distance anywhere, and no stretch back and forth
	N = Track.net([one, two] + many, C)
	var longest := 0.0
	var folds := 0
	for w in N.ways:
		for i in w.i.size() - 1:
			longest = maxf(longest, N.at[w.i[i]].distance_to(N.at[w.i[i + 1]]))
			folds += 1 if i > 0 and w.i[i - 1] == w.i[i + 1] else 0
	ok(longest < float(C.step) * 2.6 and folds == 0, "no gaps and no folds in a line (longest step %.2f m, %d folds)" % [longest, folds])
	# exactly the same way for two goods
	N = Track.net([one, one.duplicate()], C)
	ok(goods.call(N, 20.1) == [18] and N.ways.size() == 2, "two goods on exactly the same way: one line, both counted")
	var again := Track.net([one, two] + many, C)
	ok(str(Track.net([one, two] + many, C).at) == str(again.at), "the same trips always give the same lines")
	var kept := str(two.path)
	Track.net([two, one], C)
	ok(str(two.path) == kept, "the trips' own ways are not touched: people walk by them")
	ok(Track.net([], C).ways.is_empty(), "no trips, no lines")
	ok(Track.line_width(1) >= float(Track.cfg.clear.width.min) and Track.line_width(500) == float(Track.cfg.clear.width.max) and Track.line_width(30) > Track.line_width(3), "more goods, a wider line, within bounds")
	var K: Dictionary = Track.cfg.clear.key
	ok("%s: %s, %s, %s" % [K.text, K.quick, K.slow, K.very_slow] == "The carry is: easy, long, hard", "the words of the key")
	for sh in ["arrows", "arrows_behind", "arrows_behind_marks", "in_use_mask", "in_use_line"]:
		ok(ResourceLoader.exists("res://shaders/%s.gdshader" % sh), "the shader %s is there" % sh)


## X4, second go (25 Dec 2026): what the judge found.
func _mends() -> void:
	var X: Dictionary = Track.cfg.clear
	var least := float(X.net.least)
	# a trip between two neighbours still has an arrow, and one shorter than anything breaks nothing
	var a := Vector2(80, -60)
	var b := Vector2(83, -60)
	for p in [PackedVector2Array(), PackedVector2Array([Vector2(81.2, -60), Vector2(81.8, -60)])]:
		var q := TrackView._long_enough(p, a, b, least)
		ok(Track.length_of(q) >= least and (q[-1] - q[0]).normalized().dot(Vector2(1, 0)) > 0.99, "a trip with %.1f m of ground between its buildings is drawn %.2f m long, the right way" % [Track.length_of(p), Track.length_of(q)])
		var N := Track.net([{"path": q, "n": 3, "effort": 3.0}], X.net)
		ok((N.ways as Array).size() == 1, "and has its line")
	ok((Track.net([{"path": PackedVector2Array([a, a + Vector2(0.6, 0)]), "n": 3, "effort": 1.0}], X.net).ways as Array).is_empty(), "a way of 0.6 m is no line")
	# a way that turns back to the foot of some stairs goes straight across; a street corner and a bend between two streets stay
	var L := float(X.hook[0])
	var sh := float(X.hook[1])
	var hook := PackedVector2Array([Vector2(82, -60), Vector2(69, -61.2), Vector2(70.6, -59.5), Vector2(56, -62)])
	var cutoff := Track.no_hooks(hook, L, sh)
	var back := 0
	for i in cutoff.size() - 1:
		if cutoff[i + 1].x > cutoff[i].x + 0.01:
			back += 1
	ok(back == 0 and cutoff[0] == hook[0] and cutoff[-1] == hook[-1], "a hook of 2 m is left out, both ends stay: %s" % [cutoff])
	for p in [PackedVector2Array([Vector2(0, 0), Vector2(20, 0), Vector2(20, 20)]), PackedVector2Array([Vector2(0, 0), Vector2(20, 0), Vector2(20, 4), Vector2(0, 4)])]:
		ok(Track.no_hooks(p, L, sh) == p, "a corner and a bend stay as they are")
	var view := TrackView.new()
	view._draw_net({"at": PackedVector2Array(), "ways": [], "links": {}}, [], false, X, Track.cfg.colours, {})
	ok(true, "and no line at all is drawn without a word")
	view.free()
	# the ground jumps up 1.6 m and down again: the line is a ramp on both sides, never in the ground, never steep
	var at := PackedVector2Array()
	var up := PackedFloat32Array()
	var links := {}
	for i in 40:
		at.append(Vector2(i * 0.8, 0))
		up.append(2.0 + (1.6 if i > 15 and i < 24 else 0.0))
		if i > 0:
			links[Vector2i(i - 1, i)] = {}
			links[Vector2i(i, i - 1)] = {}
	var ground := up.duplicate()
	TrackView._soft_rise(up, at, links, float(X.steep), int(X.soft_times))
	var steepest := 0.0
	var under := 0.0
	for i in 40:
		under = maxf(under, ground[i] - up[i])
		if i > 0:
			steepest = maxf(steepest, absf(up[i] - up[i - 1]) / 0.8)
	ok(under <= 0.0 and steepest <= float(X.steep) + 0.02, "over a wall the line rises %.2f m a metre at most and is never in the ground" % steepest)
	ok(up[5] == 2.0 and up[19] < 3.7, "and lies on the ground before and on the paving above (%.2f, %.2f)" % [up[5], up[19]])
	var hill := PackedFloat32Array()
	for i in 40:
		hill.append(i * 0.8 * 0.5)
	var was := hill.duplicate()
	TrackView._soft_rise(hill, at, links, float(X.steep), int(X.soft_times))
	ok(range(40).all(func(i): return absf(hill[i] - was[i]) < 0.001), "on a flight of steps up a slope it stays on the steps")
	# the white line goes round a simple shape: a store house of 12,000 triangles, a wall with its window, a chimney
	var root := Node3D.new()
	PropKit.add(root, "store_house", Vector3.ZERO)
	var S := InUseShape.of(root, X.in_use)
	var full: AABB = (root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).get_aabb()
	var box := AABB(S.at[0], Vector3.ZERO)
	for q in S.at:
		box = box.expand(q)
	ok((S.whole as Array).is_empty() and S.idx.size() / 3 < 2500, "the store house's shape for the white line has %d triangles (tools/bake_outlines.gd: run it again after changing a model)" % (S.idx.size() / 3))
	ok(box.position.distance_to(full.position) < 0.25 and box.end.distance_to(full.end) < 0.25, "and is as big as the store house (%s, %s)" % [str(box), str(full)])
	root.free()
	root = Node3D.new()
	for size in [Vector3(2.4, 2.9, 0.4), Vector3(0.9, 2.4, 0.9)]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		root.add_child(mi)
	S = InUseShape.of(root, X.in_use)
	ok(S.at.size() == 8 and S.idx.size() == 36 and (S.whole as Array).size() == 1, "a piece of wall counts as a box, a chimney as itself")
	var out_faces := 0                                          # (every triangle of the box looks outwards or inwards alike: it is a closed box)
	for i in range(0, 36, 3):
		var n3: Vector3 = (S.at[S.idx[i + 1]] - S.at[S.idx[i]]).cross(S.at[S.idx[i + 2]] - S.at[S.idx[i]])
		out_faces += 1 if absf(n3.normalized().dot((S.at[S.idx[i]] + S.at[S.idx[i + 1]] + S.at[S.idx[i + 2]]).normalized())) > 0.1 and n3.length() > 0.1 else 0
	ok(out_faces == 12, "with all its twelve triangles (%d)" % out_faces)
	root.free()
	# X4, third go (25 Dec 2026): the near roof tiles stand up in front of the plain roof, so they are in the shape too, near and far by turns
	var view2 := TrackView.new()
	get_root().add_child(view2)
	view2.set_process(false)
	root = Node3D.new()
	get_root().add_child(root)
	var hung := func(name: String, a0: float, a1: float) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		(mi.mesh as BoxMesh).size = Vector3(4, 2, 4)
		mi.name = name
		mi.visibility_range_begin = a0
		mi.visibility_range_end = a1
		root.add_child(mi)
	hung.call("RoofTilesFar", 0.0, 0.0)
	view2._kept = view2._white_line(root)
	ok(view2._kept.size() == 2, "a house whose near tiles are not made yet: a mask and a line")
	RoofTiles.built += 1
	(root.get_child(0) as GeometryInstance3D).visibility_range_begin = 90.0
	hung.call("RoofTilesNear", 0.0, 90.5)
	view2._roofs_came()
	ok(view2._kept.size() == 4, "made again once the near tiles are there: both roofs are in it (%d)" % view2._kept.size())
	ok(view2._kept.filter(func(n): return n.visibility_range_end == 90.5).size() == 2 and view2._kept.filter(func(n): return n.visibility_range_begin == 90.0).size() == 2, "each seen only when its own roof is")
	var now := view2._kept.duplicate()
	RoofTiles.built += 1
	view2._roofs_came()
	ok(view2._kept == now, "another house's tiles change nothing here")
	view2.free()
	root.free()
	ok(float(X.in_use.nearer[0]) >= float(X.in_use.nearer[1]) and float(X.in_use.nearer_house[0]) >= float(X.in_use.nearer_house[1]) and not (X.in_use.leave as Array).has("RoofTilesNear"), "no part that is seen is kept out of the mask")
	# fish starts at the boat, but only when the boat lies somewhere else than in the house
	var trip := PackedVector2Array([Vector2(10, 0), Vector2(30, 0)])
	ok(Track.from_boat(trip, Vector2(14, -8)) and not Track.from_boat(trip, Vector2(10, 0)) and not Track.from_boat(PackedVector2Array(), Vector2(3, 3)), "a fishing house without a mooring keeps its own trip, from outside its wall")
