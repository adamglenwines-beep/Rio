class_name Probe
extends RefCounted
## SCRATCH (speed review, not for merging): stop-watches by name.

static var sums := {}      # name -> microseconds
static var counts := {}


static func now() -> int:
	return Time.get_ticks_usec()


## Adds the time since `since` to `name`; returns now, to carry on from.
static func add(name: String, since: int) -> int:
	var t := Time.get_ticks_usec()
	sums[name] = int(sums.get(name, 0)) + t - since
	counts[name] = int(counts.get(name, 0)) + 1
	return t


static func reset() -> void:
	sums = {}
	counts = {}


## Milliseconds for each name, divided by `per` (days or frames), biggest first.
static func table(per: float, prefix := "") -> Array:
	var rows := []
	for k in sums:
		if prefix == "" or str(k).begins_with(prefix):
			rows.append([k, float(sums[k]) / 1000.0 / maxf(per, 1.0), int(counts[k])])
	rows.sort_custom(func(a, b): return a[1] > b[1])
	return rows
