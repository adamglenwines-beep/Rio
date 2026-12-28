class_name LineChart
extends RefCounted
## P2: the scale of a small line chart and how its numbers read. (Drawn by scripts/cards/prod_chart.gd since UI2.)


## A round number at or above `v` for the top of the scale, and the step between lines.
static func scale_for(v: float) -> Array:
	if v <= 0.0:
		return [4.0, 1.0]
	var steps := [1.0, 2.0, 5.0]
	var mag := pow(10.0, floor(log(v) / log(10.0)) - 1.0)
	while true:
		for s in steps:
			var step: float = s * mag
			if step * 4.0 >= v:
				return [step * ceil(v / step), step]
		mag *= 10.0
	return [v, v]


static func _num(v: float) -> String:
	return str(roundi(v)) if absf(v - round(v)) < 0.05 else "%.1f" % v
