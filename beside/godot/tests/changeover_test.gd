extends SceneTree
## Tests for the carts plan D2 (v1.195): the store house is the changeover. Stone comes down the steps from
## the quarry to a store house by mule; a cart takes it on to a house going up, where a way with no steps
## joins the store house and the site.
##   godot --headless --path godot -s tests/changeover_test.gd

const T := preload("res://scripts/trades.gd")
const H := preload("res://scripts/households.gd")
var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAIL: ", what)
	elif OS.get_cmdline_user_args().has("--say"):
		print("ok: ", what)


## A lane through the given corners [x, z, height], with a point every metre.
func lane(corners: Array, cart := false) -> Dictionary:
	var pts := []
	var ys := []
	for c in corners.size() - 1:
		var a := Vector2(corners[c][0], corners[c][1])
		var b := Vector2(corners[c + 1][0], corners[c + 1][1])
		var n := int(a.distance_to(b))
		for i in range(0 if c == 0 else 1, n + 1):
			pts.append(a.lerp(b, float(i) / float(n)))
			ys.append(lerpf(float(corners[c][2]), float(corners[c + 1][2]), float(i) / float(n)))
	return {"pts": pts, "ys": ys, "cart": cart}


func _initialize() -> void:
	T.ready()
	H.ready()
	Carrying.ready()
	Carrying.on = true
	var C: Dictionary = Carrying.cfg
	var hh = H.new()
	var Q := int(T.cfg.trades.quarry.yield)
	var SW := float(C.site_work)
	# the quarry is at the top of a flight of steps (30 cm a metre); the store house stands at the bottom,
	# where a level street leads on to a house going up
	var steps := lane([[0, 0, 30.0], [100, 0, 0.0]])
	var street := lane([[100, 0, 0.0], [200, 0, 0.0]])
	var hs := [{"id": "q", "at": Vector2(2, 4), "y": 29.4, "home_floors": 6, "function": "quarry"},
		{"id": "low", "at": Vector2(190, 4), "y": 0.0, "home_floors": 0, "function": "home"},
		{"id": "high", "at": Vector2(12, 4), "y": 26.4, "home_floors": 0, "function": "home"}]
	var sv := [{"kind": "store_house", "at": Vector2(104, -3), "y": 0.0}]
	var town := {"lanes": [steps, street], "houses": hs, "services": sv, "stock": {}, "carry": {"mules": 3, "carts": 1, "queue": {}, "sites": ["low"]}}
	var w: Dictionary = T.work(town, hh)
	var G: Dictionary = w.carry.goods.stone
	ok(int(G.mule) > 0 and int(G.cart) == 0 and int(w.carry.cart_blocked) > 0, "quarry to store house: the steps stop the cart, the mules bring the stone down (%d by mule, %d by the quarrymen's own hands, %d by cart)" % [int(G.mule), int(G.own), int(G.cart)])
	ok(int(w.made.get("stone", 0)) == 6 * Q, "all %d stone reach the town's stock at the store house" % (6 * Q))
	ok(int(w.carry.sites) == 1 and int(w.carry.sites_cart) == 1, "store house to building site: a way with no steps joins them, so the cart can take the stone on")
	ok(is_equal_approx(Carrying.site_by_cart(w.carry), SW) and float(w.carry.cart) >= SW, "the cart carries the site's %d loads (it had %d work left over)" % [int(SW), int(w.carry.cart)])
	ok(is_equal_approx(Carrying.site_speed(w.carry, 1, 0.25), 1.0), "and the house goes up at full speed")
	ok(Carrying.words(w.carry).contains("By cart to building sites today: %d of the %d loads" % [int(SW), int(SW)]) and Carrying.words(w.carry).contains("it reaches 1 of them"), "the cart shed's card counts those trips: '%s'" % Carrying.words(w.carry).get_slice("\n", Carrying.words(w.carry).get_slice_count("\n") - 1))
	# a site at the top of the steps: the cart cannot take anything on to it
	var up: Dictionary = T.work(town.merged({"carry": {"mules": 3, "carts": 1, "queue": {}, "sites": ["high"]}}, true), hh)
	ok(int(up.carry.sites_cart) == 0 and is_zero_approx(Carrying.site_by_cart(up.carry)), "a house going up at the top of the steps: no cart reaches it from the store house")
	ok(Carrying.words(up.carry).contains("behind steps"), "and the card says it is behind steps")
	var none: Dictionary = T.work(town.merged({"carry": {"mules": 0, "carts": 1, "queue": {}, "sites": ["high"]}}, true), hh)
	ok(Carrying.site_speed(none.carry, 1, 0.25) < 1.0 and float(none.carry.cart) >= SW, "with no mule or porter that house goes up slowly, though the cart stands idle with %d work to spare (speed %d%%)" % [int(none.carry.cart), roundi(Carrying.site_speed(none.carry, 1, 0.25) * 100.0)])
	Carrying.cfg.changeover.on = false
	ok(is_equal_approx(Carrying.site_speed(none.carry, 1, 0.25), 1.0), "switched off (as before v1.195): the cart's spare work counts for it, steps or not")
	Carrying.cfg.changeover.on = true
	# both sites: the cart serves the one it can reach, the mules the other
	var both: Dictionary = T.work(town.merged({"carry": {"mules": 3, "carts": 1, "queue": {}, "sites": ["low", "high"]}}, true), hh)
	ok(int(both.carry.sites) == 2 and int(both.carry.sites_cart) == 1 and is_equal_approx(Carrying.site_by_cart(both.carry), SW), "two houses going up, one each side: the cart carries for one (%d of %d loads)" % [int(Carrying.site_by_cart(both.carry)), int(SW * 2.0)])
	# a cart road (D1) is a way with no steps even where it climbs
	var road := lane([[100, 0, 0.0], [200, 0, 26.0]], true)
	var lane_same := lane([[100, 0, 0.0], [200, 0, 26.0]])
	var hs2: Array = hs.duplicate(true)
	hs2[1].y = 23.4
	var by_lane: Dictionary = T.work({"lanes": [steps, lane_same], "houses": hs2, "services": sv, "stock": {}, "carry": {"mules": 3, "carts": 1, "queue": {}, "sites": ["low"]}}, hh)
	var by_road: Dictionary = T.work({"lanes": [steps, road], "houses": hs2, "services": sv, "stock": {}, "carry": {"mules": 3, "carts": 1, "queue": {}, "sites": ["low"]}}, hh)
	ok(int(by_lane.carry.sites_cart) == 0 and int(by_road.carry.sites_cart) == 1, "a stepped lane to the site stops the cart; the same way drawn as a cart road (v1.194) lets it through")
	# no store house: nowhere to change over
	var bare: Dictionary = T.work({"lanes": [steps, street], "houses": hs, "services": [], "stock": {}, "carry": {"mules": 3, "carts": 1, "queue": {}, "sites": ["low"]}}, hh)
	ok(int(bare.carry.sites_cart) == 0, "with no store house there is nowhere to change over: the cart reaches no site")
	# a caller that names no sites (an older one) is counted as before
	var old: Dictionary = T.work(town.merged({"carry": {"mules": 0, "carts": 1, "queue": {}}}, true), hh)
	ok(not old.carry.has("sites") and is_equal_approx(Carrying.left_for_sites(old.carry), Carrying.left(old.carry)), "a day worked out without the list of sites counts the cart's spare work as before")
	print("Changeover tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
