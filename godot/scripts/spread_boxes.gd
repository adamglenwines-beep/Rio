class_name SpreadBoxes
extends RefCounted
## O12: small boxes on the screen (marks over places, pills beside arrows) that make room for each other and for boxes that stay where they are. Rules only, nothing is drawn here.
## Each box starts from where it was a moment ago, so that nothing jumps while the camera moves.


## items: [{"want": the middle it would like, "size", "c": where its middle is now (changed here)}]. fixed: boxes that do not give way. area: the screen's part to stay in. gap: the clear space between two.
static func step(items: Array, fixed: Array, area: Rect2, gap: float, times := 12) -> void:
	for n in times:
		var pull := 0.25 if n < times - 5 else 0.0             # (the last rounds only push, so that they end apart)
		for i in items.size():
			var a: Dictionary = items[i]
			a.c = (a.c as Vector2).lerp(a.want, pull)
			for r: Rect2 in fixed:
				var by := push(a.c, a.size, r.get_center(), r.size, gap)
				a.c += by
			for j in i:
				var b: Dictionary = items[j]
				var by := push(a.c, a.size, b.c, b.size, gap)
				a.c += by * 0.5
				b.c -= by * 0.5
		for a in items:
			var half: Vector2 = a.size * 0.5
			a.c = (a.c as Vector2).clamp(area.position + half, (area.end - half).max(area.position + half))


## How far a must move to stand clear of b, the shortest way (zero: it does already).
static func push(a: Vector2, a_size: Vector2, b: Vector2, b_size: Vector2, gap: float) -> Vector2:
	var d := a - b
	var over := (a_size + b_size) * 0.5 + Vector2(gap, gap) - d.abs()
	if over.x <= 0.0 or over.y <= 0.0:
		return Vector2.ZERO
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
