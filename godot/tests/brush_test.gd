extends SceneTree
## Tests for the function brush (Uses.brush, A4). Run from the repo root:
##   godot --headless --path godot -s tests/brush_test.gd

const U := preload("res://scripts/uses.gd")
const T := preload("res://scripts/trades.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


## A row of houses 8 m apart along x; `shore[i]`, `woods[i]` = metres to the sea and the woods.
func row(shore: Array, woods: Array) -> Array:
	var out := []
	for i in shore.size():
		var x := i * 8.0
		out.append({"kind": "house", "m": Vector2(x, 0), "a": Vector2(x - 3, 0), "b": Vector2(x + 3, 0), "w": 6.0, "use": "home", "floors": 2,
			"poly": [Vector2(x - 3, 0), Vector2(x + 3, 0), Vector2(x + 3, 8), Vector2(x - 3, 8)], "shore": shore[i], "near": {"woods": woods[i], "stone": 500.0}})
	return out


func count(h: Array, use: String) -> int:
	var n := 0
	for x in h:
		n += 1 if x.use == use else 0
	return n


func drag(h: Array, use: String, x0: float, x1: float) -> Dictionary:
	var tot := {"set": 0, "skipped": {}}
	var x := x0
	while x <= x1:
		var r := U.brush(h, Vector2(x, 2), 4.0, use)
		tot.set += int(r.set)
		x += 1.0
	return tot


func _init() -> void:
	U.ready()
	T.ready()
	var lim := float(T.cfg.trades.fishing.shore_within)
	var wl := float(T.cfg.trades.woodcutter.near_within)
	U.choices = []
	# five houses near the shore, two too far
	var h := row([10, 12, 15, 20, lim - 1, lim + 5, lim + 60], [500, 500, 500, 500, 500, 500, 500])
	var r := drag(h, "fishing", -4, 60)
	ok(int(r.set) == 5 and count(h, "fishing") == 5, "dragging along the row makes the five near the shore fishing families")
	ok(h[5].use == "home" and h[6].use == "home", "the two too far from the sea are skipped")
	ok(U.choices.size() == 5, "each change is kept as the player's choice")
	r = drag(h, "fishing", -4, 60)
	ok(int(r.set) == 0, "dragging again changes nothing")
	var one := U.brush(h, Vector2(40, 2), 4.0, "fishing")
	ok(int(one.skipped) == 1 and str(one.why) != "", "a skipped house gives its reason")
	# a short stroke only touches what it passes
	h = row([10, 10, 10, 10, 10, 10], [500, 500, 500, 500, 500, 500])
	U.choices = []
	drag(h, "fishing", 0, 9)
	ok(count(h, "fishing") == 2, "a short stroke changes only the houses under it")
	# the brush respects each trade's own ground
	h = row([10, 10, 10, 10], [5, wl - 1, wl + 1, 900])
	U.choices = []
	drag(h, "woodcutter", -4, 40)
	ok(count(h, "woodcutter") == 2 and h[2].use == "home" and h[3].use == "home", "the woodcutter brush takes only houses near the woods")
	drag(h, "quarry", -4, 40)
	ok(count(h, "quarry") == 0, "the quarry brush takes none: the stone is too far")
	drag(h, "fishing", -4, 40)
	ok(count(h, "fishing") == 4 and count(h, "woodcutter") == 0, "a later stroke replaces the earlier function")
	drag(h, "home", -4, 40)
	ok(count(h, "home") == 4, "the plain home brush clears them again")
	var annex := {"kind": "annex", "m": Vector2(0, 0), "poly": [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 2), Vector2(-1, 2)], "use": "home"}
	h.append(annex)
	drag(h, "fishing", -4, 40)
	ok(annex.use == "home", "added pieces are not houses and are left alone")
	print("Brush tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
