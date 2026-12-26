extends "res://tests/qa/layouts.gd"
## Part B: the layouts of the plot reviews, by name, near the port on Capraia: Adam's crossing (the ground of his purple lines), a sharp
## junction, the end of a row, a small gap, lanes that converge, rows back to back, and small loops. Planned with the old rows and the tidier ones:
##   godot --headless --path godot -- --play --plotdraw --askplots --qa=res://tests/qa/rows.gd --both --each --plans=/tmp/plans.json
##   python3 tools/run/draw_plans.py /tmp/plans.json /tmp/plans
## Flags: those of layouts.gd (--only= takes names here).


func _list(_n: int, _kinds: Array, _rng: RandomNumberGenerator) -> Array:
	var out := []
	for k in PLACES:
		var p: Dictionary = PLACES[k]
		out.append({"name": k, "kind": "named"}.merged(p))
	for across in [12.0, 14.0, 15.0, 18.0, 24.0]:               # loops, by the ground inside the lanes, each with its road
		var r: float = across * 0.5 + 1.5
		var c := Vector2(76, -34)
		out.append({"name": "loop%d" % int(across), "kind": "loop", "lanes": [_arc(c, r, 0.0, TAU, 16), [c + Vector2(r, 0), c + Vector2(r + 8, 1), Vector2(97, -32)]],
			"shape": _arc(c, r, 0.0, TAU * 0.95, 19), "closed": [0]})
	return out


const PLACES := {
	# the ground of Adam's picture: the shore road (on the right) crossed by a lane at 45 degrees
	"adam": {"lanes": [[Vector2(95.2, -46), Vector2(94.0, -26), Vector2(92.6, -4), Vector2(92.0, 10)], [Vector2(64, -37), Vector2(80, -21), Vector2(93.4, -8), Vector2(98, -3)]],
		"shape": [Vector2(66, -40), Vector2(78, -41), Vector2(93, -36), Vector2(92, -8), Vector2(91, 9), Vector2(79, 8), Vector2(66, -18)]},
	# review 1: a lane that ends at another at a sharp angle
	"sharp": {"lanes": [[Vector2(95.2, -46), Vector2(94.0, -26), Vector2(92.6, -4), Vector2(92.0, 10)], [Vector2(66, -36), Vector2(80, -21), Vector2(92.6, -6)]],
		"shape": [Vector2(68, -40), Vector2(80, -42), Vector2(93, -38), Vector2(92, -8), Vector2(88, -4), Vector2(76, -8), Vector2(66, -22)]},
	# review 2: the wide side of a junction
	"wide": {"lanes": [[Vector2(95.2, -46), Vector2(94.0, -26), Vector2(92.6, -4), Vector2(92.0, 10)], [Vector2(66, -34), Vector2(80, -20), Vector2(92.8, -8)]],
		"shape": [Vector2(68, -32), Vector2(80, -20), Vector2(92, -8), Vector2(91, 9), Vector2(80, 8), Vector2(66, -18)]},
	# review 3: a row that ends against another at nearly a right angle
	"rowend": {"lanes": [[Vector2(58, -46), Vector2(76, -47), Vector2(96, -46)], [Vector2(74, -46), Vector2(77, -30), Vector2(79, -10)]],
		"shape": [Vector2(58, -45), Vector2(94, -45), Vector2(93, -34), Vector2(90, -14), Vector2(66, -14), Vector2(58, -34)]},
	# review 4: a small loop, half round, against the shore road
	"smallloop": {"lanes": [[Vector2(95.2, -46), Vector2(94.0, -26), Vector2(92.6, -4), Vector2(92.0, 10)],
		[Vector2(94.5, -34), Vector2(88, -35), Vector2(81.5, -32.5), Vector2(77.6, -27.5), Vector2(77, -22), Vector2(79.6, -17), Vector2(85, -13.6), Vector2(93.2, -13)]],
		"shape": [Vector2(94, -33), Vector2(88, -34), Vector2(82, -31.5), Vector2(78.6, -27), Vector2(78, -22), Vector2(80.4, -17.8), Vector2(85.4, -14.6), Vector2(93, -14)]},
	# review 5: two lanes that come together slowly
	"converge": {"lanes": [[Vector2(94, -50), Vector2(92.5, -30), Vector2(91, -4)], [Vector2(74, -50), Vector2(82, -28), Vector2(90.4, -5)]],
		"shape": [Vector2(76, -50), Vector2(94, -50), Vector2(92, -30), Vector2(91, -6), Vector2(84, -24)]},
	# and more slowly than that: too fine a point for a corner house
	"narrow": {"lanes": [[Vector2(94, -56), Vector2(93, -30), Vector2(91.4, -4)], [Vector2(83.6, -56), Vector2(87.4, -30), Vector2(91.2, -4.2)]],
		"shape": [Vector2(85, -56), Vector2(93.5, -56), Vector2(92.4, -30), Vector2(91, -6), Vector2(88, -28)]},
	# review 6: two rows back to back
	"backs": {"lanes": [[Vector2(58, -48), Vector2(76, -47), Vector2(95, -46)], [Vector2(60, -34), Vector2(78, -34.5), Vector2(94, -32)], [Vector2(94.6, -48), Vector2(94, -30)]],
		"shape": [Vector2(60, -47), Vector2(94, -46), Vector2(93, -33), Vector2(76, -33), Vector2(60, -35)]},
	# a straight row with bends
	"straight": {"lanes": [[Vector2(58, -52), Vector2(72, -50), Vector2(86, -49), Vector2(96, -42), Vector2(95, -24), Vector2(93, -6)]],
		"shape": [Vector2(58, -56), Vector2(86, -56), Vector2(96, -42), Vector2(93, -8), Vector2(83, -8), Vector2(80, -38), Vector2(58, -42)]},
}
