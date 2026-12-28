extends SceneTree
## V5: the shadows of the clouds (scripts/cloud_shadows.gd, data/look.json v5). The sum of the shader is done here once more, on a grid of the map.
## godot --headless --path godot --script tests/cloud_shadows_test.gd
var n := 0
var bad := 0
var img: Image
var C: Dictionary

func ok(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1
		print("FAILED: ", what)


func grey(uv: Vector2) -> float:                           # as the graphics card reads it: between four dots
	var s := float(img.get_width())
	var q := Vector2(fposmod(uv.x, 1.0), fposmod(uv.y, 1.0)) * s - Vector2(0.5, 0.5)
	var i := Vector2i(q.floor())
	var f := q - q.floor()
	var g := func(x: int, y: int) -> float: return img.get_pixel(posmod(x, int(s)), posmod(y, int(s))).r
	return lerpf(lerpf(g.call(i.x, i.y), g.call(i.x + 1, i.y), f.x), lerpf(g.call(i.x, i.y + 1), g.call(i.x + 1, i.y + 1), f.x), f.y)


func shade(p: Vector2, clock: float) -> float:             # 0 = sun, 1 = full shadow
	var a := grey(CloudShadows.turn("a") * (p - CloudShadows.drift("a", clock)))
	var b := grey(CloudShadows.turn("b") * (p - CloudShadows.drift("b", clock)))
	var e := CloudShadows.edge(clock)
	return smoothstep(e.x, e.y, lerpf(a, b, float(C.b.share)))


func _init() -> void:
	C = CloudShadows.cfg()
	img = (load("res://textures/cloud_shadow.png") as Texture2D).get_image()
	# the hours
	for h in [0.0, 3.0, 5.9, 6.0, 18.0, 18.1, 21.0]:
		ok(CloudShadows.light(sin((h - 6.0) / 12.0 * PI)) == 0.0, "none at %.1f o'clock" % h)
	for h in [8.0, 12.0, 16.0]:
		ok(CloudShadows.light(sin((h - 6.0) / 12.0 * PI)) == 1.0, "all of it at %.0f o'clock" % h)
	var was := 0.0
	for i in 25:
		var now := CloudShadows.light(sin((6.0 + i * 0.25 - 6.0) / 12.0 * PI))
		ok(now >= was and now - was < 0.35, "it comes softly in the morning")
		was = now
	ok(CloudShadows.dark(0.0) == 0.0, "nothing is taken away at night")
	ok(CloudShadows.dark(1.0) >= 0.45 and CloudShadows.dark(1.0) <= 0.6, "clearly seen (26 Dec 2026, Adam: stronger), and no stain")
	ok(C.deep[0] == C.deep[2] and C.deep[1] == C.deep[2] and C.deep[0] <= 0.03, "neither bluer nor warmer, and black stays black")
	# the wind
	for w in ["a", "b"]:
		var d := CloudShadows.drift(w, 10.0)
		ok(d.normalized().dot(Wind.way()) > 0.999, "it drifts the way the wind blows")
		ok(d.length() >= 40.0 and d.length() <= 70.0, "4 to 7 m a second")
	# the picture has no seam
	var side := img.get_width()
	var seam := 0.0
	var inner := 0.0
	for i in side:
		seam = maxf(seam, maxf(absf(img.get_pixel(0, i).r - img.get_pixel(side - 1, i).r), absf(img.get_pixel(i, 0).r - img.get_pixel(i, side - 1).r)))
		for j in range(1, side):
			inner = maxf(inner, absf(img.get_pixel(j, i).r - img.get_pixel(j - 1, i).r))
	ok(seam <= inner, "no seam: %.3f at the edge, %.3f inside" % [seam, inner])
	# how much of the map lies in shade, how soft the edges are, how large the patches
	for clock in [0.0, 135.0, 405.0, 1000.0, 5000.0]:
		var dark := 0.0
		var steep := 0.0
		var some := 0
		var runs := []
		for y in range(-1500, 1500, 60):
			var before := shade(Vector2(-1500, y), clock)
			var run := 0
			for x in range(-1490, 1500, 10):
				var s := shade(Vector2(x, y), clock)
				steep = maxf(steep, absf(s - before))
				dark += s
				some += 1
				if s > 0.5:
					run += 10
				elif run > 0:
					runs.append(run)
					run = 0
				before = s
		runs.sort()
		dark /= some
		print("  at %.0f s: %.0f %% of the map in shade; steepest edge %.2f in 10 m; the middle patch %d m across, the largest %d m" % [clock, dark * 100.0, steep, runs[runs.size() / 2], runs[-1]])
		ok(dark > 0.15 and dark < 0.5, "between a sixth and half of the map in shade")
		ok(steep < 0.97, "no hard edge: over 10 m from sun to shade at the very least")
		ok(runs[runs.size() / 2] >= 100 and runs[runs.size() / 2] <= 400 and runs[-1] < 1000, "patches of the right size")
	# stronger patches, but fewer: the day as a whole is hardly darker. (0.33 dark over 31 % of the map took 0.10 of the light before; the picture shows half of the difference.)
	var most_of := 0.0
	var on_the_whole := 0.0
	for k in 12:
		var part := 0.0
		for i in 900:
			part += shade(Vector2((i % 30) * 100.0 - 1500.0, (i / 30) * 100.0 - 1500.0), k * 225.0) / 900.0
		on_the_whole += part * CloudShadows.dark(1.0) / 12.0
		most_of = maxf(most_of, part)
	print("  light taken away on the whole: %.3f; most of the map in shade at one time: %.2f" % [on_the_whole, most_of])
	ok(on_the_whole < 0.16 and most_of < 0.4, "the day does not turn grey")
	# it is the same patch a little later, further down the wind
	var off := 0.0
	var still := 0.0
	for i in 400:
		var p := Vector2(randf_range(-900, 900), randf_range(-900, 900)) if false else Vector2((i * 137) % 1800 - 900, (i * 211) % 1800 - 900)
		off = maxf(off, absf(shade(p, 20.0) - shade(p + CloudShadows.drift("a", 10.0) * 0.94, 30.0)))
		still = maxf(still, absf(shade(p, 20.0) - shade(p, 30.0)))
	ok(off < 0.3 and off < still * 0.4, "the patch wanders with the wind: %.2f (standing still %.2f)" % [off, still])
	# no repeat to be seen: nowhere within 3 km does the map look like itself again
	var grid := []
	for y in 60:
		for x in 60:
			grid.append(shade(Vector2(x, y) * 50.0, 0.0))
	var most := 0.0
	for dy in range(0, 60, 2):
		for dx in range(-60, 61, 2):
			if Vector2(dx, dy).length() * 50.0 < 500.0:
				continue
			var a := []
			var b := []
			for y in range(0, 60, 4):
				for x in range(0, 60, 4):
					a.append(grid[y * 60 + x])
					b.append(shade(Vector2(x + dx, y + dy) * 50.0, 0.0))
			most = maxf(most, alike(a, b))
	print("  most alike to itself further off: %.2f (1 = the same)" % most)
	ok(most < 0.75, "no repeat within 3 km")
	# its place in the order of painting: after the sea (0) and the sails (1), before every line and mark (2 and more)
	var node := CloudShadows.new()
	ok(node.mat.render_priority == 2 and node.sorting_offset < -10000.0, "after the sea and the sails, before the marks")
	ok(node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "it throws no shadow itself")
	node.free()
	print("%d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)


func alike(a: Array, b: Array) -> float:
	var ma := 0.0
	var mb := 0.0
	for i in a.size():
		ma += a[i] / a.size()
		mb += b[i] / a.size()
	var ab := 0.0
	var aa := 0.0
	var bb := 0.0
	for i in a.size():
		ab += (a[i] - ma) * (b[i] - mb)
		aa += (a[i] - ma) ** 2
		bb += (b[i] - mb) ** 2
	return ab / maxf(sqrt(aa * bb), 0.0001)
