class_name Abreast
extends RefCounted
## PAIR1 (29 Dec 2026): people who set out together do not walk in one another. The rules send those of one house, or the porters of one store, off in the same moment (or a blink apart), on the same way and at the
## same pace; here each gets a place of their own in the little group: two side by side, the next two a step behind. Drawing only: who walks when, and what they carry, stays as the rules have it.
## Rules only, no drawing here. Numbers: data/live_view.json "abreast" and "child_behind_m".

const FOLK := ["person", "child", "shopper"]


## Everybody who sets out, of all these loads and ways back, by the door he comes out of: door -> {[carrier, when he left]: [when, his house, is he a child, carrier]}.
static func doors(lists: Array) -> Dictionary:
	var all := {}
	for L: Array in lists:
		for ld: Dictionary in L:
			if str(ld.get("who", "")) in FOLK:
				var id := str(ld.get("carrier", ld.get("id", "")))
				(all.get_or_add(door_of(str(ld.from)), {}) as Dictionary)[[id, ld.left]] = [float(ld.left), id.get_slice("#", 0).substr(id.find(":") + 1), str(ld.who) == "child", id]
	return all


## The families of one house ("home:zone:4:7/0" and "/1") come out of one door.
static func door_of(from: String) -> String:
	return from.get_slice("#", 0).get_slice("/", 0)


## The places of all who come out of one door (one of `doors`): {[carrier, when he left]: his place in the group (spot)}. The same places whatever the order of the lists.
## far: (hour) -> how many metres one has walked by then since some fixed moment. N: data/live_view.json (child_behind_m, abreast).
static func places(D: Dictionary, far: Callable, N: Dictionary) -> Dictionary:
	var behind := float(N.child_behind_m)
	var side := float(N.abreast.side_m)
	var clear := float(N.abreast.clear_m)
	var reach := float(N.abreast.near_m)
	var out := {}
	if D.size() == 1:                                          # (alone: a child on its own walks as it always did, a little behind)
		for key: Array in D:
			out[key] = 1 if D[key][2] else 0
		return out
	var keys := D.keys()
	keys.sort_custom(func(a, b): return D[a] < D[b])            # (the first to leave first; then house by house, a grown-up before the child: so a child has its place beside its own)
	var near: Array = []                                        # those just before him: [metres walked when he left, metres behind, to the side]
	for key: Array in keys:
		var e: Array = D[key]
		var at := float(far.call(e[0]))
		while not near.is_empty() and at - float(near[0][0]) >= reach:
			near.pop_front()
		var p := 1 if e[2] else 0
		if not near.is_empty():
			for q: int in ([2, 1] if e[2] else [0, 2, 1]) + range(3, 24):
				var s := spot(q, behind, side)
				var free := true
				for o: Array in near:
					if Vector2(at - float(o[0]) + float(s[0]) - float(o[1]), float(s[1]) - float(o[2])).length() < clear:
						free = false
						break
				if free:
					p = q
					break
		var s := spot(p, behind, side)
		near.append([at, s[0], s[1]])
		out[key] = p
	return out


## Place `p` of a group: [metres behind the first, metres to the side of the way they would walk on]. 0 the first, 2 beside him and half a step back, 1 and 3 behind these two, and so on.
static func spot(p: int, behind: float, side: float) -> Array:
	if p < 4:
		var beside := p >> 1
		return [behind * (float(p & 1) + 0.5 * beside), -side * beside]
	return [behind * (2.0 + float((p - 4) >> 1) + 0.5 * float(p & 1)), -side * float(p & 1)]
