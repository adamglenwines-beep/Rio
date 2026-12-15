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
	var on_shared := hd.filter(func(h): return (h.at as Vector2).y == 0.0 and (h.at as Vector2).x > J.x)
	ok(on_shared.size() <= ceili((S.x - J.x) / float(Track.cfg.arrow_every)) + 1, "one row of heads on the joined stretch, not three (%d)" % on_shared.size())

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
	ok(Track.width_of(1000) * 2.0 + float(Track.cfg.width.gap) + 2.0 * float(Track.cfg.edge) <= 3.0, "even the widest two fit in a 3 m lane with their rims")
	# 7. no numbers on arrows, green, and pictures
	ok(Track.cfg.colours.line[1] > Track.cfg.colours.line[0] and Track.cfg.colours.line[1] > Track.cfg.colours.line[2], "the arrows are green")
	ok(str(Track.icon_of("fish")) == "fish" and str(Track.icon_of("salted_fish")) == "salted_fish", "fish and salted fish have their own pictures")
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)
