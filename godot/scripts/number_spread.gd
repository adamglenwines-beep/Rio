class_name NumberSpread
extends RefCounted
## X4 (25 Dec 2026): the numbers over places, boats and carriers never cover each other: one that would is moved up. Rules only, on the screen's
## flat surface: this file draws nothing (track_view.gd moves the numbers). Numbers: data/track.json -> clear.numbers.
##
## Nothing jumps: a number begins to make room for another while that is still some way beside it, so its height changes evenly as they come closer
## and part again. Which of two stands below is kept until it is clearly wrong; then the two change places in a moment, gliding.

var ups := {}                               # id -> how far up it stands now, in pixels
var _low := {}                              # id -> where it is taken to stand when the order from below upwards is made (the stubbornness)
var _was := {}                              # id -> its place last time


## items: [{"id", "x", "y": the middle of its own place on the screen, y downwards; "w", "h"}]. Gives {id: how many pixels up it belongs}.
## apart: the clear space between two; soft: from how far beside each other two begin to make room; low: {id: y} for the order.
static func places(items: Array, apart: float, soft: float, low := {}) -> Dictionary:
	var n := items.size()
	var order := range(n)
	var key := PackedFloat64Array()
	for it in items:
		key.append(float(low.get(it.id, it.y)))
	order.sort_custom(func(a, b): return key[a] > key[b] or (key[a] == key[b] and str(items[a].id) < str(items[b].id)))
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
func step(items: Array, delta: float, C: Dictionary, big := 1.0) -> Dictionary:
	var low := {}
	var move := PackedFloat32Array()                          # how far the picture as a whole went up or down: that changes no order
	for it in items:
		if _was.has(it.id):
			move.append(float(it.y) - float(_was[it.id]))
	move.sort()
	var all := (move[(move.size() - 1) / 2] + move[move.size() / 2]) * 0.5 if not move.is_empty() else 0.0
	for it in items:
		var band := float(it.h) * float(C.stubborn)
		low[it.id] = clampf(float(_low.get(it.id, it.y)) + all, float(it.y) - band, float(it.y) + band) if _low.has(it.id) else float(it.y)
	var want := places(items, float(C.apart) * big, float(C.soft) * big, low)
	var now := {}
	_was = {}
	for it in items:
		var up := float(want[it.id])
		if ups.has(it.id):                                      # one that was not there before stands in its place at once
			var had := float(ups[it.id])                            # while things move evenly it is where it belongs; when two change places it glides there
			up = move_toward(had, up, maxf(float(C.glide) * big, absf(up - had) * float(C.quick)) * delta)
		now[it.id] = up
		_was[it.id] = float(it.y)
	ups = now
	_low = low
	return ups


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
