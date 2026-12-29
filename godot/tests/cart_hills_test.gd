extends SceneTree
## BAKE1 (29 Dec 2026): the bare hills for the Cart road rules come with the game (scripts/cart_hills.gd, made by tools/bake_hills.gd).
##   godot --headless --path godot -s tests/cart_hills_test.gd
## 1. The files are what the sums give now, to the last bit, for every island. If this fails, an island's ground or a number in data/cart_roads.json has changed: run tools/bake_hills.gd and commit the files.
## 2. A changed ground, a changed number, a damaged or a missing file is noticed, and the answer is still the right one.
## 3. Adam's question: a terrace changes the ground. Built, half built, made higher and lower, taken away, a levelled piazza, a quay, saved and loaded: after each step the map that began with the file is held
##    against (a) the one that began with the sums and went the same way: every bit; (b) one worked out for the whole island as it stands then; (c) the whole island cell by cell as if all of it had
##    just changed: classes the same, heights and slopes to within 0.0001, and what a cart road may do on 400 stretches the same.

var fails := 0
var checks := 0
var most := 0.0                          # the greatest difference seen in (b) and (c)
var rough := 0                           # cells whose class differs in (b) or (c)


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)
	elif OS.get_cmdline_user_args().has("--say"):
		print("ok: ", what)


func _init() -> void:
	PlotField.land = "island"
	PlotField.hill = true
	Island.ready("capraia")
	PlotField.valley_parts(0.0, 0.0)
	CartRoads.ready()
	Terraces.ready()
	_files()
	_noticed()
	for i in Island.isles.size():
		_built(i)
	print("Cart hill tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


## The bare hill as the sums give it now.
func _sums(i: int) -> Dictionary:
	var M := CartRoads._bare(i)
	CartRoads._work_out(i, M, Rect2i(0, 0, M.n, M.n), {})
	M.hill = M.cls
	return M


func _bits(a: Dictionary, b: Dictionary) -> bool:
	for k in ["h", "hs", "slope"]:
		if a[k].to_byte_array() != b[k].to_byte_array():
			return false
	return a.cls == b.cls and a.hill == b.hill and str(a.count) == str(b.count)


func _files() -> void:
	ok(Island.isles.size() == 4, "four islands")
	for i in Island.isles.size():
		var s := _sums(i)
		var M := CartRoads._bare(i)
		var t := Time.get_ticks_usec()
		var there := CartHills.read(i, M)
		t = Time.get_ticks_usec() - t
		M.hill = M.cls
		ok(there, "%s: its file is there and fits (if not: run tools/bake_hills.gd and commit data/islands)" % Island.isles[i].name)
		ok(there and _bits(M, s), "%s: the file is what the sums give, to the last bit (read in %.1f ms)" % [Island.isles[i].name, t / 1000.0])
		CartRoads.reset()
		ok(_bits(CartRoads.map(i), s), "%s: the map the game asks for is the same" % Island.isles[i].name)
	CartRoads.reset()
	CartRoads.ahead()
	for i in Island.isles.size():
		while not CartRoads.there(i):
			OS.delay_msec(1)
		ok(_bits(CartRoads.map(i), _sums(i)), "%s: and the one read beside the game" % Island.isles[i].name)
	CartRoads.reset()


func _noticed() -> void:
	var i := Island.index_of("palmaria")
	var isle: Dictionary = Island.isles[i]
	var read := func() -> bool: return CartHills.read(i, CartRoads._bare(i))
	var right := func() -> bool:
		CartRoads.reset()
		return _bits(CartRoads.map(i), _sums(i))
	var bare := _sums(i)
	# another ground
	var h: PackedFloat32Array = isle.h
	var other := h.duplicate()
	var k := (int(isle.n) / 2) * int(isle.n) + int(isle.n) / 2
	other[k] += 0.001
	isle.h = other
	ok(not read.call() and right.call(), "one height a millimetre off is noticed, and the hill worked out")
	isle.h = h
	ok(read.call(), "the ground as it was: the file fits again")
	# other numbers
	for e in [["smooth", 7.0], ["land", 0.5], ["grade", 0.25], ["cross", 0.4]]:
		var was = CartRoads.cfg[e[0]]
		CartRoads.cfg[e[0]] = e[1]
		ok(not read.call() and right.call() and not _bits(CartRoads.map(i), bare), "another `%s` is noticed, and the hill worked out with it" % e[0])
		CartRoads.cfg[e[0]] = was
	var cell: float = isle.cell
	isle.cell = 2.0
	ok(not read.call(), "another size of the cells is noticed")
	isle.cell = cell
	for e in [["step", 3.0], ["wall", [1.0, 1.0]], ["part", 99], ["about", "x"]]:
		var was = CartRoads.cfg[e[0]]
		CartRoads.cfg[e[0]] = e[1]
		ok(read.call() and _bits(_sums(i), bare), "`%s` has nothing to do with the bare hill: the file still fits" % e[0])
		CartRoads.cfg[e[0]] = was
	# Windows: a text file with other line ends gives the same numbers, so the same mark
	var text := FileAccess.get_file_as_string("res://data/cart_roads.json").replace("\r\n", "\n")
	var mark := CartHills.mark(i)
	var cfg: Dictionary = CartRoads.cfg
	CartRoads.cfg = JSON.parse_string(text.replace("\n", "\r\n"))
	ok(CartHills.mark(i) == mark and read.call(), "cart_roads.json with Windows line ends: the same mark")
	CartRoads.cfg = cfg
	# files that are not whole
	var good := FileAccess.get_file_as_bytes(CartHills.path(i))
	CartHills.dir = "user://hills_test/"
	DirAccess.make_dir_recursive_absolute(CartHills.dir)
	var write := func(b: PackedByteArray) -> void:
		var f := FileAccess.open(CartHills.path(i), FileAccess.WRITE)
		f.store_buffer(b)
		f.close()
	ok(not read.call() and right.call(), "no file: the hill is worked out")
	write.call(good)
	ok(read.call(), "a whole one there is read")
	var spoilt := good.duplicate()
	spoilt[good.size() / 2] ^= 1
	write.call(spoilt)
	ok(not read.call() and right.call(), "one wrong bit in it is noticed")
	write.call(good.slice(0, good.size() - 5))
	ok(not read.call() and right.call(), "a file cut short is noticed")
	var turned := PackedByteArray()                            # (what git on Windows does to a file it takes for text)
	for b in good:
		if b == 10:
			turned.append(13)
		turned.append(b)
	write.call(turned)
	ok(turned.size() > good.size() and not read.call() and right.call(), "a file with its line ends turned round is noticed")
	DirAccess.remove_absolute(CartHills.path(i))
	DirAccess.remove_absolute(CartHills.dir)
	CartHills.dir = "res://data/islands/"
	var git := FileAccess.get_file_as_string("res://../.gitattributes")
	ok(git.contains("godot/data/islands/*.bin binary"), "git is told to leave the files alone (.gitattributes)")
	CartRoads.reset()


# ---------------------------------------------------------------- what is built

var _file := {}                          # the map that began with the file
var _calc := {}                          # the one that began with the sums


## Each of the two goes on from where it was, as if it were the only one.
func _go_on(i: int, M: Dictionary, little: bool) -> void:
	CartRoads._maps = {i: M}
	if little:                                                 # (as in play: a little in each picture)
		while CartRoads.catch_up(i, 1):
			pass
	CartRoads.map(i)


func _look(i: int, what: String, little := false, whole := false) -> void:
	_go_on(i, _calc, little)
	_go_on(i, _file, little)
	what = "%s, %s" % [Island.isles[i].name, what]
	ok(_bits(_file, _calc) and str(_file.shares) == str(_calc.shares), "%s: every bit as when it begins with the sums" % what)
	# (b) the whole island as it stands, from the sums
	var b := _sums(i)
	CartRoads._maps = {i: b}
	CartRoads.map(i)
	_near(b, what + ": as one worked out now")
	var n: int = _file.n
	if n > 250 and not whole:                                  # (the two big islands: only at the steps that count, it takes a second each time)
		return
	# (c) every cell as if it had just changed, in two halves (so that it does not go the short way of the bare hill)
	var c := CartRoads._bare(i)
	var halves := [Rect2i(0, 0, n, n / 2), Rect2i(0, n / 2, n, n - n / 2)]
	for r in halves:
		CartRoads._shown(i, c, r)
	for r in halves:
		CartRoads._work_out(i, c, r, CartRoads._raised(i, c, r))
	_near(c, what + ": as the whole island cell by cell")
	# what a cart road may do
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var ends := []
	var s: Dictionary = Island.isles[i]
	var spots := (Terraces.walls.map(func(w): return w.line[w.line.size() / 2]) + Levelling.pads.map(func(p): return p.at)).filter(func(p): return Island.which(p.x, p.y) == i)
	for q in 400:
		var mid: Vector2 = s.at + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * float(s.half) * 0.8
		if q % 2 == 0 and not spots.is_empty():                  # (half of them by what is built)
			mid = spots[q / 2 % spots.size()] + Vector2(rng.randf_range(-12, 12), rng.randf_range(-12, 12))
		ends.append([mid, mid + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(2.0, 14.0)])
	var says := []
	for M in [_file, c]:
		CartRoads._maps = {i: M}
		M["seen"] = CartRoads._town()
		says.append(ends.map(func(e):
			var a := CartRoads.check(e[0], e[1])
			return [a.ok, a.why, a.bad]))
	ok(says[0] == says[1], "%s: a cart road may do the same on 400 stretches (%d of them allowed)" % [what, says[0].filter(func(a): return a[0]).size()])


func _near(b: Dictionary, what: String) -> void:
	var off := 0.0
	for k in ["hs", "slope"]:
		var x: PackedFloat32Array = _file[k]
		var y: PackedFloat32Array = b[k]
		if x != y:
			for q in x.size():
				off = maxf(off, absf(x[q] - y[q]))
	most = maxf(most, off)
	var other := 0
	if _file.cls != b.cls:
		for q in b.cls.size():
			other += int(_file.cls[q] != b.cls[q])
	rough += other
	ok(other == 0 and off < 0.0001 and _file.h == b.h, "%s: %d classes differ, heights and slopes by %.7f at most" % [what, other, off])


## A place on an island where a wall of 24 m can stand at every height it can have there; if there is none, a shorter one.
func _place(i: int) -> Dictionary:
	for half in [12.0, 9.0, 7.0, 5.0]:
		var P := _place_of(i, half)
		if P.ok:
			print("  %s: a terrace of %.0f m" % [Island.isles[i].name, P.long])
			return P
	return {"ok": false}


func _place_of(i: int, half: float) -> Dictionary:
	var s: Dictionary = Island.isles[i]
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for q in 3000:
		var p: Vector2 = s.at + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * float(s.half) * 0.8
		var mid := Terraces.snap(p)
		if mid.is_empty():
			continue
		var P: Dictionary = Terraces.Draft.new(Terraces.run(mid, false, half)[-1], Callable(), mid.K).to(Terraces.run(mid, true, half)[-1])
		if not P.ok or int(P.isle) != i or float(P.long) < half * 1.6:
			continue
		var w := Terraces.shape(P)
		w.merge({"id": 99, "paid": 0, "crop": "", "built": 1.0})
		P["heights"] = Terraces.heights().filter(func(h): return bool(Terraces.at_height(w, h, Callable()).ok))
		if P.heights.size() >= (2 if str(s.name) == "gorgona" else 3):      # (nowhere on Gorgona is there room for the highest)
			return P
	return {"ok": false}


func _built(i: int) -> void:
	Terraces.reset()
	Levelling.pads = []
	Levelling.pads_new()
	CartRoads.reset()
	_file = CartRoads._bare(i)
	ok(CartHills.read(i, _file), "%s: begins with its file" % Island.isles[i].name)
	_file.hill = _file.cls
	_calc = _sums(i)
	var bare := _sums(i)
	most = 0.0
	rough = 0
	_look(i, "nothing built")
	var P := _place(i)
	ok(P.ok, "%s: a place for a terrace" % Island.isles[i].name)
	if not P.ok:
		return
	var w := Terraces.add(P, {"paid": int(P.stone)})
	_look(i, "a terrace", false, true)
	ok(_file.cls != bare.cls, "%s: a terrace does change the classes" % Island.isles[i].name)
	Terraces.set_built(w.id, 0.4)
	_look(i, "a part of it built", true)
	Terraces.set_built(w.id, 1.0)
	w = Terraces.walls[0]
	for high in [P.heights[-1], P.heights[0]]:
		if high == Terraces.high_of(w):
			continue
		var n := Terraces.begin_again(w, Terraces.at_height(w, high, Callable()), {"laying": {}})
		Terraces.grow(n, 0.5)
		_look(i, "half way to %.1f m" % high, true, true)
		Terraces.finish(n)
		w = Terraces.walls[0]
		ok(absf(Terraces.high_of(w) - high) < 0.001, "%s: it is %.1f m high" % [Island.isles[i].name, high])
		_look(i, "%.1f m high" % high)
	var mid: Vector2 = P.line[P.line.size() / 2]
	var up := Terraces.grad(i, mid).normalized()
	var on := mid - up * 14.0
	Levelling.pads = [{"at": on, "r": 9.0, "y": Terraces.hill(i, on) + 0.5}]
	Levelling.pads_new()
	_look(i, "a levelled piazza by it")
	Levelling.pads[0].y += 0.5                                 # (its level is changed)
	Levelling.pads_new()
	_look(i, "the piazza half a metre higher", true)
	var wet := Vector2.INF
	var m: int = _file.n
	for k in range(0, m * m, 7):
		var p := CartRoads.spot(i, k / m, k % m)
		if k % m > 8 and k % m < m - 8 and k / m > 8 and k / m < m - 8 and Terraces.hill(i, p) < -0.5 and Terraces.hill(i, p) > -1.5:
			wet = p
			break
	Levelling.pads.append({"at": wet, "r": 5.0, "y": 1.1})
	Levelling.pads_new()
	_look(i, "and a quay", false, true)
	ok(int(_file.cls[_no(i, wet)]) == 1, "%s: the quay is flat ground" % Island.isles[i].name)
	# saved, everything forgotten as when another town is opened, and loaded: it begins with the file again
	var kept := var_to_str([Terraces.to_save(), Levelling.pads])
	var was := _file.duplicate(true)
	Terraces.reset()
	Levelling.pads = []
	Levelling.pads_new()
	_look(i, "all gone for a moment")
	var back: Array = str_to_var(kept)
	Terraces.from_save(back[0])
	Levelling.pads = back[1]
	Levelling.pads_new()
	_look(i, "all there again", true)
	_file = CartRoads._bare(i)
	CartHills.read(i, _file)
	_file.hill = _file.cls
	_calc = _sums(i)
	_look(i, "saved and loaded", true, true)
	ok(_file.cls == was.cls and str(_file.shares) == str(was.shares), "%s: the same classes as before it was saved" % Island.isles[i].name)
	Terraces.remove(Terraces.walls[0].id)
	_look(i, "the terrace taken away", false, true)
	Levelling.pads = []
	Levelling.pads_new()
	_look(i, "nothing left")
	ok(_file.cls == bare.cls, "%s: the bare hill's classes again" % Island.isles[i].name)
	print("  %s: against a fresh working-out heights and slopes differ by %.7f at most, classes in %d cells" % [Island.isles[i].name, most, rough])
	CartRoads.reset()


func _no(i: int, p: Vector2) -> int:
	var f := CartRoads._cell(i, p)
	return roundi(f.y) * int(Island.isles[i].n) + roundi(f.x)
