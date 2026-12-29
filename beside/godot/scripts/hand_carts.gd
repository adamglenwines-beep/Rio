extends CartLoads
## HC2 (29 Dec 2026): what the dockhouse's workers push, as it is seen: a wooden sack truck (kit/props/street/sack_truck.glb), tipped back to the hands, its two small wheels turning, and on it a small stack that
## tells what the good is, not how many: closed crates with the good in an open one on top, a barrel by itself, a block of stone. (HC1 had the kit's big hand cart here.) Drawing only; numbers in data/cart_loads.json
## "truck". MoversView says where each one is (clear, push, done, every frame).


## Both hands of whoever pushes it are at `grip`; `where` = where he stands and which way he goes, upright; slope = how much the way rises a metre; ahead = how much higher the ground is `ahead_m` before him than
## at his feet; metres = how far he has walked; `goods` the most first, `n` of all of them.
func push(where: Transform3D, slope: float, ahead: float, grip: Vector3, metres: float, goods: Array, n: int) -> void:
	var C: Dictionary = cfg.truck
	var axle := Vector3(0, float(C.axle[0]), float(C.axle[1]))
	var arm := Vector2(float(C.grip[1]), float(C.grip[0])) - Vector2(axle.z, axle.y)      # from the axle to the handles, as it stands: [z, y]
	var up := axle.y * sqrt(1.0 + slope * slope)
	var at := Vector2(grip.z + arm.length() * 0.6, ahead + up)
	for i in 4:                                               # the wheels stand on the ground as far before him as the handles in his hands allow (steep down hill he has them by their ends)
		at.x = grip.z + sqrt(maxf(0.09, arm.length_squared() - pow(grip.y - at.y, 2.0)))
		at.y = ahead + (at.x - float(C.ahead_m)) * slope + up
	var tip := atan2(grip.z - at.x, grip.y - at.y) - atan2(arm.x, arm.y)
	var foot := Transform3D(Basis.IDENTITY, -axle)
	var it := where * Transform3D(Basis(Vector3.RIGHT, tip), Vector3(0, at.y, at.x)) * foot
	_put_all("truck frame", it, func(): return [[{"prop": "sack_truck", "variant": "Empty", "mesh": "frame"}, Transform3D.IDENTITY]])
	_put_all("truck wheels", where * Transform3D(Basis(Vector3.RIGHT, fposmod(metres / axle.y, TAU)), Vector3(0, at.y, at.x)) * foot, func(): return [[{"prop": "sack_truck", "variant": "Empty", "mesh": "wheels"}, Transform3D.IDENTITY]])
	if n <= 0 or goods.is_empty() or not bool(cfg.on):
		return
	var good := str(goods[0])
	var lev := how_much(good, n)
	seen[good] = int(seen.get(good, 0)) + 1
	_put_all("%s %d" % [good, lev], it, func(): return stack(good, lev))


## 1 small, 2 medium, 3 a full trip of this good.
static func how_much(good: String, n: int) -> int:
	var part := float(n) / maxf(1.0, float(LiveFish.load_of("handcart", good)))
	return 1 if part <= float(cfg.truck.levels[0]) else (2 if part <= float(cfg.truck.levels[1]) else 3)


## What stands on it: [[part, Transform3D on the upright truck], ...]. The same every time.
static func stack(good: String, lev: int) -> Array:
	ready_()
	var C: Dictionary = cfg.truck
	var G: Dictionary = C.goods.get(good, C.goods.default)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(good)
	var out := []
	var y := float(C.floor)
	var deep := 0.0
	var pile := []
	if G.has("under"):
		for i in int(G.n[lev - 1]):
			pile.append(C.under[G.under])
	for i in int((G.get("tops", [1, 1, 1]) as Array)[lev - 1]):
		pile.append(G)
	for P: Dictionary in pile:
		var k := float((P.get("grow", [1, 1, 1]) as Array)[lev - 1])
		var b := Basis(Vector3.UP, deg_to_rad(float(P.get("turn", 0.0)) + rng.randf_range(-1.0, 1.0) * float(P.get("lean", 1.2))))
		if P.has("on_end"):                                     # its length stands up, its foot lies against the back
			b = b * Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0))
		var at := Transform3D(b.scaled_local(Vector3.ONE * k), Vector3(rng.randf_range(-0.006, 0.006), y, float(C.back) + float(P.deep) * k * (0.5 if not P.has("on_end") else 0.0)))
		for p in P.parts:
			var s = p.get("scale", 1.0)
			var sv := Vector3(float(s[0]), float(s[1]), float(s[2])) if s is Array else Vector3.ONE * float(s)
			var off: Array = p.get("across", [0, 0])
			out.append([p, at * Transform3D(Basis.from_scale(sv), Vector3(float(off[0]), float(p.get("up", 0.0)), float(off[1])))])
		y += float(P.high) * k
		deep = maxf(deep, float(P.deep) * k)
	var R: Dictionary = C.ropes.get(str(G.get("rope", "Box")), {})
	var tied = G.get("tied", C.tied)
	if tied is Array:
		tied = tied[lev - 1]
	if not R.is_empty() and float(tied) > 0.0:
		var wide := float(G.get("wide", R.wide)) * (float((G.get("grow", [1, 1, 1]) as Array)[lev - 1]))
		out.append([{"prop": "sack_truck", "variant": "Rope" + str(G.get("rope", "Box")), "colours": {"Rope": C.rope}}, Transform3D(Basis.from_scale(Vector3(wide / float(R.wide), 1.0, deep / float(R.deep))),
			Vector3(0, float(C.floor) + (y - float(C.floor)) * float(tied), float(C.back)))])
	return out


## Everything a list names (made once, by `what`) stands at `where` in this picture.
func _put_all(key: String, where: Transform3D, what: Callable) -> void:
	if not _plans.has(key):
		var P := []
		for q in what.call():
			var k := str(q[0].get("prop")) + str(q[0].get("variant", "")) + str(q[0].get("mesh", "")) + str(q[0].get("colours", {}))
			if not _of.has(k):
				_of[k] = _made(q[0])
			for one in _of[k]:
				P.append([one.mm, (q[1] as Transform3D) * (one.sit as Transform3D)])
		_plans[key] = P
	for q in _plans[key]:
		if not _want.has(q[0]):
			_want[q[0]] = []
		_want[q[0]].append(where * (q[1] as Transform3D))
