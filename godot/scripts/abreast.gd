class_name Abreast
extends RefCounted
## PAIR1 (29 Dec 2026): people who set out together do not walk in one another. The rules send those of one house, or the porters of one store, off in the same moment (or a blink apart), on the same way and at the
## same pace; here each gets a place of their own in the little group: two side by side, the next two a step behind. Drawing only: who walks when, and what they carry, stays as the rules have it.
## Rules only, no drawing here. Numbers: data/live_view.json "abreast" and "child_behind_m".

const FOLK := ["person", "child", "shopper"]


## Who sets out together, of all these loads and ways back: [carrier, when he left] -> his place in the group (spot). The same places whatever the order of the lists.
## walked: (hour, hour) -> how many metres one walks between the two. N: data/live_view.json (child_behind_m, abreast).
static func places(lists: Array, walked: Callable, N: Dictionary) -> Dictionary:
	var behind := float(N.child_behind_m)
	var side := float(N.abreast.side_m)
	var clear := float(N.abreast.clear_m)
	var doors := {}
	for L: Array in lists:
		for ld: Dictionary in L:
			if str(ld.get("who", "")) in FOLK:                    # (the families of one house, "home:zone:4:7/0" and "/1", come out of one door)
				var id := str(ld.get("carrier", ld.get("id", "")))
				(doors.get_or_add(str(ld.from).get_slice("#", 0).get_slice("/", 0), {}) as Dictionary)[[id, ld.left]] = [float(ld.left), id.get_slice("#", 0).substr(id.find(":") + 1), str(ld.who) == "child", id]
	var out := {}
	for door: String in doors:
		var D: Dictionary = doors[door]
		var keys := D.keys()
		keys.sort_custom(func(a, b): return D[a] < D[b])          # (the first to leave first; then house by house, a grown-up before the child: so a child has its place beside its own)
		var near: Array = []                                    # those just before him: [when, metres behind, to the side, key, his place]
		for key: Array in keys:
			var e: Array = D[key]
			near = near.filter(func(q): return float(walked.call(q[0], e[0])) < float(N.abreast.near_m))
			if near.is_empty():
				near.append([e[0], behind if e[2] else 0.0, 0.0])   # (alone so far; a child on its own walks as it always did, a little behind)
				out[key] = 1 if e[2] else 0
				continue
			for p: int in ([2, 1] if e[2] else [0, 2, 1]) + range(3, 24):
				var s := spot(p, behind, side)
				if near.all(func(q): return Vector2(float(walked.call(q[0], e[0])) + s[0] - q[1], s[1] - q[2]).length() >= clear):
					near.append([e[0], s[0], s[1]])
					out[key] = p
					break
	return out


## Place `p` of a group: [metres behind the first, metres to the side of the way they would walk on]. 0 the first, 2 beside him and half a step back, 1 and 3 behind these two, and so on.
static func spot(p: int, behind: float, side: float) -> Array:
	if p < 4:
		var beside := p >> 1
		return [behind * (float(p & 1) + 0.5 * beside), -side * beside]
	return [behind * (2.0 + float((p - 4) >> 1) + 0.5 * float(p & 1)), -side * float(p & 1)]
