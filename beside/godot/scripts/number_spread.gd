class_name NumberSpread
extends RefCounted
## X4 (25 Dec 2026): the numbers over places, boats and carriers never cover each other: one that would is moved up. Rules only, on the screen's
## flat surface: this file draws nothing (track_view.gd moves the numbers). Numbers: data/track.json -> clear.numbers.
##
## Nothing jumps: a number begins to make room for another while that is still some way beside it, so its height changes evenly as they come closer
## and part again. Which of two stands below is kept until it is clearly wrong; then the two change places in a moment, gliding.

var ups := {}                               # id -> how far up it stands now, in pixels
var _low := {}                              # id -> where it is taken to stand when the order from below upwards is made (the stubbornness)
var _was := {}                              # id -> its place last time (the item)
var _order := []                            # the ids from below upwards, as they were taken last time
var _want := {}                             # id -> how far up it belonged last time


## items: [{"id", "x", "y": the middle of its own place on the screen, y downwards; "w", "h"}]. Gives {id: how many pixels up it belongs}.
## apart: the clear space between two; soft: from how far beside each other two begin to make room; low: {id: y} for the order.
static func places(items: Array, apart: float, soft: float, low := {}) -> Dictionary:
	return _stack(items, _from_below(items, low), apart, soft)


static func _from_below(items: Array, low: Dictionary) -> Array:
	var order := range(items.size())
	var key := PackedFloat64Array()
	for it in items:
		key.append(float(low.get(it.id, it.y)))
	order.sort_custom(func(a, b): return key[a] > key[b] or (key[a] == key[b] and str(items[a].id) < str(items[b].id)))
	return order


static func _stack(items: Array, order: Array, apart: float, soft: float) -> Dictionary:
	var x := PackedFloat32Array()
	var y := PackedFloat32Array()
	var w := PackedFloat32Array()
	var h := PackedFloat32Array()
	var out := {}
	for i: int in order:
		var it: Dictionary = items[i]
		var ix := float(it.x)
		var iw := float(it.w) * 0.5
		var ih := float(it.h) * 0.5
		var iy := float(it.y)
		for j in x.size():
			var clear := absf(ix - x[j]) - iw - w[j] - apart     # the space between them, sideways
			if clear >= soft:
				continue
			var need := ih + h[j] + apart
			if clear > 0.0:
				var u := 1.0 - clear / soft
				need *= u * u * (3.0 - 2.0 * u)
				if iy < y[j]:                                    # (above it already: it only keeps its distance)
					iy = minf(iy, y[j] - need)
				else:
					iy = lerpf(iy, minf(iy, y[j] - need), u * u * (3.0 - 2.0 * u))
			else:
				iy = minf(iy, y[j] - need)
		x.append(ix)
		y.append(iy)
		w.append(iw)
		h.append(ih)
		out[it.id] = float(it.y) - iy
	return out


## A step of time: where each number belongs now, and how far it has got. C = track.json clear.numbers, big = the screen's height against 900.
## What the camera and the carriers do to it a number follows at once, so two never slide over each other; only when two change places, or one comes or goes,
## does it glide. When the camera has jumped to another view, every number stands in its place at once.
func step(items: Array, delta: float, C: Dictionary, big := 1.0) -> Dictionary:
	var apart := float(C.apart) * big
	var soft := float(C.soft) * big
	var low := {}
	var dx := PackedFloat32Array()                            # how far the picture as a whole went: that changes no order
	var dy := PackedFloat32Array()
	for it in items:
		if _was.has(it.id):
			dx.append(float(it.x) - float(_was[it.id].x))
			dy.append(float(it.y) - float(_was[it.id].y))
	var all := Vector2(_middle(dx), _middle(dy))
	var far := PackedFloat32Array()                           # and how far each went besides
	for i in dx.size():
		far.append(Vector2(dx[i], dy[i]).distance_to(all))
	var jumped := _middle(far) > float(C.jump) * big
	for it in items:
		var band := float(it.h) * float(C.stubborn)
		low[it.id] = clampf(float(_low.get(it.id, it.y)) + all.y, float(it.y) - band, float(it.y) + band) if _low.has(it.id) else float(it.y)
	var order := _from_below(items, low)
	var ids := order.map(func(i): return items[i].id)
	var want := _stack(items, order, apart, soft)
	var on := want                                            # where it would belong if nobody had changed places
	if ids != _order and not jumped and not _order.is_empty():
		var now_at := {}
		for it in items:
			now_at[it.id] = it
		var old := []
		for id in _order:
			old.append(now_at.get(id, _was[id]))
		on = _stack(old, range(old.size()), apart, soft)
	var now := {}
	for it in items:
		var up := float(want[it.id])
		if ups.has(it.id) and not jumped:
			var had := float(ups[it.id])
			var went := Vector2(float(it.x) - float(_was[it.id].x), float(it.y) - float(_was[it.id].y)).length()
			var glide := float(C.glide) * big * delta
			var on_way := float(on[it.id]) - float(_want[it.id])    # (one that stands still while a quick carrier shoots past glides too)
			var most := clampf(went, glide, glide * float(C.follow))
			had += clampf(on_way, -most, most)
			up = move_toward(had, up, maxf(glide, absf(up - had) * float(C.quick) * delta))
		now[it.id] = up
	ups = now
	_was = {}
	for it in items:
		_was[it.id] = it.duplicate()
	_low = low
	_order = ids
	_want = want
	return ups


static func _middle(a: PackedFloat32Array) -> float:
	if a.is_empty():
		return 0.0
	a = a.duplicate()
	a.sort()
	return (a[(a.size() - 1) / 2] + a[a.size() / 2]) * 0.5


## How many pairs cover each other (for tests): items as above, up = {id: pixels up}.
static func covered(items: Array, up: Dictionary) -> int:
	var n := 0
	for i in items.size():
		for j in i:
			var a: Dictionary = items[i]
			var b: Dictionary = items[j]
			if absf(float(a.x) - float(b.x)) < (float(a.w) + float(b.w)) * 0.5 - 0.5 and \
					absf((float(a.y) - float(up.get(a.id, 0.0))) - (float(b.y) - float(up.get(b.id, 0.0)))) < (float(a.h) + float(b.h)) * 0.5 - 0.5:
				n += 1
	return n
