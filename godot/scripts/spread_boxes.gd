class_name SpreadBoxes
extends RefCounted
## O12: small boxes on the screen (marks over places, pills beside arrows) that make room for each other and for boxes that stay where they are. Rules only, nothing is drawn here.
## Each box starts from where it was a moment ago, so that nothing jumps while the camera moves.


## items: [{"want": the middle it would like, "size", "c": where its middle is now (changed here)}]. fixed: boxes that do not give way. area: the screen's part to stay in. gap: the clear space between two.
## times: so often they push each other (fewer when it is called every picture); look: for which one of them a free spot is looked for if it is held fast (-1 = for all).
static func step(items: Array, fixed: Array, area: Rect2, gap: float, times := 12, look := -1) -> void:
	var n := items.size()
	var c := PackedVector2Array()                              # (in packed lists and written out: it runs in every picture while the camera moves)
	var want := PackedVector2Array()
	var half := PackedVector2Array()
	var fc := PackedVector2Array()
	var fh := PackedVector2Array()
	for it: Dictionary in items:
		c.append(it.c)
		want.append(it.want)
		half.append((it.size as Vector2) * 0.5)
	for r: Rect2 in fixed:
		fc.append(r.get_center())
		fh.append(r.size * 0.5)
	for turn in times:
		var pull := 0.25 if turn < times - mini(5, times - 1) else 0.0   # (the last rounds only push, so that they end apart)
		for i in n:
			var p := c[i].lerp(want[i], pull)
			for j in fc.size():
				var o := half[i] + fh[j] + Vector2(gap, gap) - (p - fc[j]).abs()
				if o.x > 0.0 and o.y > 0.0:
					p += _off(p - fc[j], o)
			for j in i:
				var o := half[i] + half[j] + Vector2(gap, gap) - (p - c[j]).abs()
				if o.x > 0.0 and o.y > 0.0:
					var by := _off(p - c[j], o) * 0.5
					p += by
					c[j] -= by
			c[i] = p
		for i in n:
			c[i] = c[i].clamp(area.position + half[i], (area.end - half[i]).max(area.position + half[i]))
	for i in n:                                                # one that is held fast between others: the free spot nearest to where it would like to be
		if (look < 0 or i == look) and not _free(c[i], i, c, half, fc, fh, area, 0.0):
			c[i] = _spot(i, c, want, half, fc, fh, area, gap)
	for i in n:
		items[i].c = c[i]


static func _spot(i: int, c: PackedVector2Array, want: PackedVector2Array, half: PackedVector2Array, fc: PackedVector2Array, fh: PackedVector2Array, area: Rect2, gap: float) -> Vector2:
	for ring in range(1, 16):
		var best := Vector2.INF
		var parts := mini(ring * 8, 40)
		for k in parts:
			var p := want[i] + Vector2.from_angle(TAU * k / parts - PI * 0.5) * ring * 26.0
			if (best == Vector2.INF or p.distance_squared_to(c[i]) < best.distance_squared_to(c[i])) and _free(p, i, c, half, fc, fh, area, gap * 0.5):
				best = p
		if best != Vector2.INF:
			return best
	return c[i]


static func _free(p: Vector2, i: int, c: PackedVector2Array, half: PackedVector2Array, fc: PackedVector2Array, fh: PackedVector2Array, area: Rect2, gap: float) -> bool:
	var h := half[i]
	if not area.grow(1.0).encloses(Rect2(p - h, h * 2.0)):
		return false
	h += Vector2(gap - 1.0, gap - 1.0)
	for j in fc.size():
		var d := (p - fc[j]).abs() - h - fh[j]
		if d.x < 0.0 and d.y < 0.0:
			return false
	for j in c.size():
		if j != i:
			var d := (p - c[j]).abs() - h - half[j]
			if d.x < 0.0 and d.y < 0.0:
				return false
	return true


## The shortest way out: d = from the other's middle to this one's, over = how far they are in each other.
static func _off(d: Vector2, over: Vector2) -> Vector2:
	if over.x < over.y:
		return Vector2(over.x if d.x >= 0.0 else -over.x, 0.0)
	return Vector2(0.0, over.y if d.y > 0.0 else -over.y)


## How many pairs cover each other (for tests).
static func covered(items: Array, fixed: Array) -> int:
	var n := 0
	for i in items.size():
		var a := Rect2(items[i].c - items[i].size * 0.5, items[i].size)
		for j in i:
			n += 1 if a.grow(-1.0).intersects(Rect2(items[j].c - items[j].size * 0.5, items[j].size)) else 0
		for r: Rect2 in fixed:
			n += 1 if a.grow(-1.0).intersects(r) else 0
	return n
