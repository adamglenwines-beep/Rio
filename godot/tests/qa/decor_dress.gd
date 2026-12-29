extends RefCounted
## DECO1: puts decorations round a town with the tool itself: the pointer is laid on spots along its lanes and piazza, and whatever the tool allows there is put. Used by decor.gd, decor_shots.gd and the
## timing on the PC. Seeded: the same town gets the same pieces.
var f
var T
var Decor
var put := {}
var no := {}


func _init(field) -> void:
	f = field
	T = f.decor()
	Decor = T.Decor


## The pointer looks at this spot from the side `from` (a direction), from above.
func point(at: Vector3, from: Vector3) -> void:
	var eye := at + from.normalized() * 60.0
	f._ray = [eye, -from.normalized()]
	f._hover = Vector2(at.x, at.z)
	f._hover_ok = true


func tried(k: String) -> bool:
	var R: Dictionary = T.make()
	if str(R.why) != "" or (R.m.is_empty() and not R.has("end")):
		no["%s: %s" % [k, R.why]] = int(no.get("%s: %s" % [k, R.why], 0)) + 1
		return false
	return true


func on_ground(k: String, p: Vector2) -> bool:
	T.kind = k
	T.first = {}
	point(Vector3(p.x, f.walk_y(p), p.y), Vector3(0.2, 2.0, 0.3))
	if not tried(k):
		return false
	T.put(T.make().m)
	T._nth += 1
	put[k] = int(put.get(k, 0)) + 1
	return true


## At a wall of a house, u of the way along, so high over the ground.
func wall_ray(h: Dictionary, i: int, u: float, high: float) -> bool:
	var P := PackedVector2Array(h.poly)
	var a := P[i - 1]
	var b := P[i]
	if a.distance_to(b) < 2.0:
		return false
	var o := (b - a).normalized().orthogonal()
	if o.dot((a + b) * 0.5 - (h.m as Vector2)) < 0.0:
		o = -o
	var p := a.lerp(b, u)
	var y: float = f.walk_y(p + o * 0.6) + high
	var at := Vector3(p.x, y, p.y)
	f._ray = [at + Vector3(o.x, 0.35, o.y) * 2.2, -Vector3(o.x, 0.35, o.y).normalized()]
	f._hover = p + o * 0.8
	f._hover_ok = true
	return true


func on_wall(k: String, h: Dictionary, i: int, u: float) -> bool:
	T.kind = k
	T.first = {}
	if not wall_ray(h, i, u, 3.0) or not tried(k):
		return false
	T.put(T.make().m)
	put[k] = int(put.get(k, 0)) + 1
	return true


## From this wall to whatever stands across the lane.
func across(k: String, h: Dictionary, i: int, u: float, slant := 0.0) -> bool:
	T.kind = k
	T.first = {}
	if not wall_ray(h, i, u, 4.4):
		return false
	var A: Dictionary = T.end_here()
	if not A.has("on") or A.has("why") or A.on != "wall":
		return false
	var out: Vector2 = (A.o as Vector2).rotated(slant)
	var X: Dictionary = T.hit((A.p as Vector3) + Vector3(out.x, 0, out.y) * 0.4, Vector3(out.x, 0, out.y), 14.0)
	if X.is_empty() or absf(X.n.y) > 0.3 or X.d < 2.0:
		return false
	T.first = A
	f._ray = [(X.p as Vector3) + X.n * 2.0 + Vector3.UP * 0.4, (-(X.n as Vector3) * 2.0 - Vector3.UP * 0.4).normalized()]
	f._hover_ok = false
	if not tried(k):
		T.first = {}
		return false
	T.put(T.make().m)
	T.first = {}
	put[k] = int(put.get(k, 0)) + 1
	return true


## Round a town: so many of all sorts together, nearest to `mid` first.
func dress(mid: Vector2, most: int, seed_ := 1) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var was: int = Decor.made.size()
	f.tool = "decor"
	var houses: Array = f.plots.houses.filter(func(h): return str(h.get("kind", "")) != "annex" and f.house_nodes.has(h.key))
	houses.sort_custom(func(a, b): return (a.m as Vector2).distance_squared_to(mid) < (b.m as Vector2).distance_squared_to(mid))
	# lamp posts and pots along the lanes' edges, trees where there is room
	var spots := []
	for L in f.plots.lines:
		var pts: PackedVector2Array = L.pts
		for i in range(2, pts.size() - 2, 5):
			var w: Vector2 = (pts[i + 1] - pts[i - 1]).normalized().orthogonal()
			spots.append(pts[i] + w * (1.5 if (i / 5) % 2 == 0 else -1.5))
	for k in 24:
		spots.append(mid + Vector2.from_angle(TAU * k / 24.0) * rng.randf_range(5.0, 12.0))
	for i in range(0, houses.size(), 2):                          # (behind and beside the houses, for the trees)
		spots.append((houses[i].m as Vector2) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(7.0, 11.0))
	spots.sort_custom(func(a, b): return (a as Vector2).distance_squared_to(mid) < (b as Vector2).distance_squared_to(mid))
	var g := 0
	var w := 0
	var n := 0
	var ground := ["lamp_post", "pot_lemon", "lamp_arm", "pot_bay", "tree_lemon", "pot_lemon", "lamp_post", "tree_oleander", "pot_bay", "tree_olive", "lamp_arm", "tree_cypress", "pot_lemon", "tree_palm", "tree_pine", "tree_fig", "tree_carob"]
	var kinds := ["bunting", "bulbs", "lamp_wall", "bunting", "bulbs", "lamp_wall_long", "bunting_pale", "lamp_wall"]
	while Decor.made.size() - was < most and (g < spots.size() or w < houses.size() * 4):
		for k in 2:
			if g < spots.size() and Decor.made.size() - was < most:
				if on_ground(ground[n % ground.size()], spots[g]):
					n += 1
				elif str(ground[n % ground.size()]).begins_with("tree"):
					n += 1
				g += 1
		if w < houses.size() * 4 and Decor.made.size() - was < most:
			var h: Dictionary = houses[w / 4]
			var i: int = w % 4 % (h.poly as Array).size()
			var kind: String = kinds[w % kinds.size()]
			var u := rng.randf_range(0.2, 0.8)
			if str(Decor.kind(kind).how) == "line":
				across(kind, h, i, u, rng.randf_range(-0.35, 0.35))
			else:
				on_wall(kind, h, i, u)
			w += 1
	f.tool = "select"
	T.kind = "bunting"
	T.last = []
	T.view.draw()
	T.after()
	return Decor.made.size() - was
