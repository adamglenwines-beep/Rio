class_name Abreast
extends RefCounted
## PAIR1 (29 Dec 2026): people who set out together do not walk in one another. The rules send those of one house, or the porters of one store, off in the same moment, on the same way and at the same pace;
## here each gets a place of their own in the little group: two side by side, the next two a step behind. Drawing only: who walks when, and what they carry, stays as the rules have it.
## Rules only, no drawing here. Numbers: data/live_view.json "abreast" and "child_behind_m".

const FOLK := ["person", "child", "shopper"]


## Who sets out together, of all these loads and ways back: carrier -> his place in the group. Grown-ups first; the same places whatever the order of the lists.
static func places(lists: Array) -> Dictionary:
	var sets := {}                                              # (the families of one house, "home:zone:4:7/0" and "/1", come out of one door)
	for L: Array in lists:
		for ld: Dictionary in L:
			if str(ld.get("who", "")) in FOLK:
				(sets.get_or_add([str(ld.from).get_slice("/", 0), ld.left], {}) as Dictionary)[str(ld.get("carrier", ld.get("id", "")))] = str(ld.who) == "child"
	var out := {}
	for key: Array in sets:
		var S: Dictionary = sets[key]
		if S.size() < 2:
			continue
		var names := S.keys()
		names.sort_custom(func(a, b): return a < b if S[a] == S[b] else not S[a])
		var taken := {}
		for id: String in names:
			var p := 0 if taken.is_empty() and not S[id] else 2 if not taken.has(2) else 1      # (the first is a grown-up; the second goes beside, half a step behind: right behind him a child is hidden, or seems to stand in him)
			while taken.has(p):
				p += 1
			taken[p] = true
			out[[id, key[1]]] = p
	return out


## Place `p` of a group: [metres behind the first, metres to the side of the way they would walk on]. 0 the first, 2 beside him, 1 and 3 behind these two, and so on.
static func spot(p: int, behind: float, side: float) -> Array:
	var row := p >> 1 & 1 if p < 4 else 0
	if p < 4:
		return [behind * (float(p & 1) + 0.5 * row), -side * row]
	return [behind * (2.0 + float((p - 4) >> 1) + 0.5 * float(p & 1)), -side * float(p & 1)]
