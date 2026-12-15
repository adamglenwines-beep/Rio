extends SceneTree
## Plan N2: Gorgona, the fourth island, in the sea (data/sea.json, data/islands/gorgona.json).
##   godot --headless --path . -s tests/gorgona_test.gd
const I := preload("res://scripts/island.gd")
var n := 0
var bad := 0

func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)

func _init() -> void:
	I.reset()
	I.only_home = false
	ok(I.ready(), "the sea is read")
	var gi := I.index_of("gorgona")
	ok(gi == I.isles.size() - 1 and gi == 3, "Gorgona is the last island of the sea (so the others keep their places in old saves): index %d" % gi)
	var g: Dictionary = I.isles[gi]
	var at: Vector2 = g.at
	ok(str(g.cfg.name) == "Gorgona" and float(g.half) == 132.0, "its own file is read (not a stand-in): %s, half %s" % [str(g.cfg.name), str(g.half)])
	for i in gi:
		var o: Dictionary = I.isles[i]
		var gap: float = maxf(absf(o.at.x - at.x), absf(o.at.y - at.y)) - float(o.half) - float(g.half)
		ok(gap > 2.0 * float(I.sea.shore_margin), "%d m of sea between Gorgona's square and %s's (centres %d m apart)" % [int(gap), str(o.name), int((o.at as Vector2).distance_to(at))])
	var sp: Array = I.springs(gi)
	ok(sp.size() == 2, "it has two springs (%s)" % str(sp))
	for s in sp:
		var q: Vector2 = s
		ok(I.which(q.x, q.y) == gi and I.parts(q.x, q.y).x > 1.5 and I.coast(q.x, q.y) > 15.0, "the spring at %s is on Gorgona, %.1f m up, %.0f m from the water" % [str(q), I.parts(q.x, q.y).x, I.coast(q.x, q.y)])
	var kinds := {}
	for r in I.resources("", gi):
		kinds[str(r.kind)] = int(kinds.get(str(r.kind), 0)) + 1
	ok(int(kinds.get("fishing", 0)) == 3 and int(kinds.get("woods", 0)) == 2 and int(kinds.get("stone", 0)) == 2 and int(kinds.get("anchovies", 0)) == 1 and kinds.size() == 4, "level 1 resources only: 3 fishing grounds, 2 woods, 2 quarry rocks, and the anchovy ground F4 added (%s)" % str(kinds))
	Chart.ready()
	Chart.reset("capraia")
	ok(not Chart.known("gorgona") and Chart.known("capraia"), "a new game does not know Gorgona: it shows as an old chart")
	ok(Origins.of_island("gorgona") == "gorgona" and str(Origins.cfg.kinds.gorgona.name) != "", "its stone has its own name: %s" % str(Origins.cfg.kinds.gorgona.name))
	# no way by land between the two plains; a way by land on Capraia as before
	Haul.ready()
	var hf := func(x: float, z: float) -> float: return I.parts(x, z).x
	var a: Vector2 = sp[0]
	var b: Vector2 = sp[1]
	var over := Haul.land_effort(a, b, hf)
	ok(is_inf(over), "there is no way by land between Gorgona's two springs (effort %s)" % str(over))
	ok(Routes.cannot(1, 2, "wood", "gozzo", {}, {"land": true, "land_effort": over}) == "There is no way by land between these towns.", "so a land route between its two towns is refused: '%s'" % Routes.cannot(1, 2, "wood", "gozzo", {}, {"land": true, "land_effort": over}))
	ok(Routes.cannot(1, 2, "fish", "gozzo", {}, {}) == "", "a sea route by gozzo between them is allowed, beach to beach")
	Haul.cfg["cliff_grade"] = 0.0
	var loose := Haul.land_effort(a, b, hf)
	Haul.cfg["cliff_grade"] = 1.2
	ok(not is_inf(loose), "without the cliff rule (--nocliffrule) the old search would have found a way over the top (effort %.0f)" % loose)
	var near := Haul.land_effort(a, a + Vector2(-25, 15), hf)
	ok(not is_inf(near) and near < 200.0, "on a plain, ways by land work as ever (25 m across the south-east plain: effort %.0f)" % near)
	var csp: Array = I.springs(0)
	if csp.size() >= 2:
		Haul.cfg["cliff_grade"] = 0.0
		var c0 := Haul.land_effort(csp[0], csp[1], hf)
		Haul.cfg["cliff_grade"] = 1.2
		var c1 := Haul.land_effort(csp[0], csp[1], hf)
		ok(not is_inf(c1) and absf(c1 - c0) < 0.5, "Capraia's two springs are joined by land exactly as before the cliff rule (effort %.0f, was %.0f)" % [c1, c0])
	print("Gorgona tests: %d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)
