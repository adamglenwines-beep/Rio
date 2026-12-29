extends SceneTree
## BW1 part 2 (28 Dec 2026; before it W1, v1.225): how calm the water is. One answer for the rule and the picture: a wall across the waves makes a calm bay behind it,
## the same wall along them does not; straight, curved, two together; taken away again it is as before; and the sea's picture says at every spot what the rule says.
##   godot --headless --path . -s tests/calm_test.gd

const O := 150.0
var checks := 0
var fails := 0
var S := {}                                                    # a bare sea with a straight shore along the top (y < -60 is land); the waves run up the picture


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	Calm.ready()
	Breakwall.ready()
	var n := int(O * 2.0)
	var img := Image.create(n, n, false, Image.FORMAT_RGH)
	var land := PackedByteArray()
	land.resize(n * n)
	for y in n:
		for x in n:
			img.set_pixel(x, y, Color(-0.2 * y + 60.0, 1.0, 0.0))
			land[y * n + x] = 1 if y < 90 else 0
	S = {"img": img, "land": land, "w": n, "h": n, "lo": Vector2(-O, -O), "to": Vector2(0, -1)}
	Calm._isles = S
	var spot := Vector2(0, -40)                                # 20 m off the shore
	ok(band([], spot) == "open", "an open shore: open water")
	var across := [Vector2(-30, -20), Vector2(30, -20)]
	var along := [Vector2(8, -60), Vector2(8, 0)]
	ok(band([across], spot) == "calm", "a wall across the waves: calm behind it (%.2f)" % share([across], spot))
	ok(band([along], spot) == "open", "the same length along the waves, 8 m beside it: open (%.2f)" % share([along], spot))
	ok(share([across], Vector2(0, -10)) > 0.98, "before it, to the sea, nothing changes")
	ok(share([across], Vector2(26, -40)) > share([across], spot) + 0.1, "the waves come a little round its end (%.2f there)" % share([across], Vector2(26, -40)))
	var curve := []
	for k in 25:
		curve.append(Vector2(0, -45) + Vector2.from_angle(deg_to_rad(5.0 + 170.0 * k / 24.0)) * 28.0)
	ok(band([curve], spot) == "calm", "a curved wall round the spot: calm (%.2f)" % share([curve], spot))
	var left := [Vector2(-34, -60), Vector2(-34, -20), Vector2(-4, -20)]
	var right := [Vector2(34, -60), Vector2(34, -20), Vector2(4, -20)]
	var aside := Vector2(16, -42)
	var one := share([left], aside)
	var two := share([left, right], aside)
	ok(Calm.band(one) == "open" and Calm.band(two) == "calm", "one arm is not enough, two with a mouth between are (%.2f, %.2f)" % [one, two])
	ok(share([left, right], spot) > two + 0.05, "right before the mouth more comes in (%.2f)" % share([left, right], spot))
	ok(is_equal_approx(share([right, left], aside), two), "in whichever order they were built")
	ok(is_equal_approx(share([across, across], spot), share([across], spot)), "the same wall twice is no calmer")
	# a cove: land on both sides far out, and a wall over its mouth
	for y in range(90, 170):
		for x in n:
			if x < 115 or x > 185:
				land[y * n + x] = 1
	S.land = land
	for y in range(90, 170):
		for x in range(115, 186):
			img.set_pixel(x, y, Color(-0.2 * y + 60.0, 0.7, 0.0))
	var mouth := [Vector2(-36, 20), Vector2(36, 20)]
	ok(Calm.band(share([], spot)) == "open" and band([mouth], spot) == "calm", "a wall that shuts a cove 60 m away calms all of it (%.2f)" % share([mouth], spot))
	# the picture and the rule, spot by spot
	var most := 0.0
	var other := 0
	var seen := 0
	for walls in [[across], [curve], [left, right], [mouth, along]]:
		var segs := pieces(walls)
		var im := ShoreWaves.calm(S, segs, Calm.cfg.walls)
		var known := {}
		for y in range(-58, 90, 5):
			for x in range(-90, 90, 5):
				var q := Vector2(x + 0.5, y + 0.5)
				var rule := Calm.share(q, segs, known)
				var seen_ := im.get_pixelv(Vector2i(q + Vector2(O, O))).g
				most = maxf(most, absf(rule - seen_))
				seen += 1
				if Calm.band(rule) != Calm.band(seen_):
					other += 1
	ok(most < 0.02 and other <= seen / 500, "the picture says what the rule says (%d spots, at most %.3f apart, %d in another band)" % [seen, most, other])
	ok(Calm.share(Vector2(INF, INF), pieces([across]), {}) == 1.0, "off the map it is open sea")
	# what it is worth
	var fish := []
	var trade := []
	for b in ["open", "half", "calm"]:
		fish.append(Calm.unload_h(b))
		trade.append(Calm.speed(b))
	print("a boat unloads in %.2f / %.2f / %.2f hours (open, half, calm); a dock's crane and hands load %.2f / %.2f / %.2f times as fast" % [fish[0], fish[1], fish[2], trade[0], trade[1], trade[2]])
	ok(fish[0] > fish[1] and fish[1] > fish[2], "a boat unloads faster the calmer the water")
	ok(is_equal_approx(trade[0], 1.0) and trade[1] > 1.0 and trade[2] > trade[1], "a trading boat loads faster too, and open water is as before")
	ok(Calm.words("calm") == "Calm water: boats here unload twice as fast as in open water" and Calm.words("half").contains("33% faster than in open water") and Calm.words("open").begins_with("Open water"), "the cards' words")
	# a list as the game has it
	var L := [{"kind": "breakwall", "pts": [Vector2(0, 0), Vector2(10, 0), Vector2(20, 5)]}, {"kind": "pier", "at": Vector2.ZERO}]
	var same := func(p: Vector2) -> Vector2: return p
	ok(Calm.segments(L, same).size() == 4, "a breakwall of two pieces is two pieces, a pier is none")
	L[0]["site"] = {}
	ok(Calm.segments(L, same).is_empty(), "one still being built calms nothing yet")
	L[0].erase("site")
	ok(Calm.segments(L, func(_p: Vector2) -> Vector2: return Vector2(INF, INF)).is_empty(), "a wall outside every island's picture is left out")
	# the real islands: the picture's first wave is the sea's, and a calm lee, half sheltered coves and open coast are all there
	Calm.fresh()
	PlotField.land = "island"
	var I := Calm.isles()
	var sea := Sea.new()
	var mat := ShaderMaterial.new()
	mat.shader = SeaMend.shader()
	sea.setup(mat, 0.0)
	ok((I.to as Vector2).distance_to(sea.waves[0][0]) < 0.001, "the waves come from where the drawn sea has them")
	sea.free()
	var by := {"open": 0, "half": 0, "calm": 0}
	var lo: Vector2 = I.lo
	for y in range(2, int(I.h), 7):
		for x in range(2, int(I.w), 7):
			if I.land[y * int(I.w) + x] == 0:
				by[Calm.band(Calm.bare(lo + Vector2(x, y)))] += 1
	print("round the bare islands: ", by)
	ok(by.open > by.half and by.half > 0 and by.calm > 0, "most of the sea is open, some coves half sheltered, a few calm")
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)


func pieces(walls: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for w in walls:
		out.append_array(Calm.pieces(PackedVector2Array(w), func(p: Vector2) -> Vector2: return p))
	return out


func share(walls: Array, q: Vector2) -> float:
	return Calm.share(q, pieces(walls), {})


func band(walls: Array, q: Vector2) -> String:
	return Calm.band(share(walls, q))
