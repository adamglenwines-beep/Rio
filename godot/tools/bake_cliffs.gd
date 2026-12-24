extends SceneTree
## C2 (stone and quay run): makes the skin of broken rock over the islands' steep ground: kit/cliffs/<island>_blocks.res. Since D1 (plots,
## checks and cliffs run) it shows only with the start flag --blockcliffs; the cliffs of the game are made by tools/cliffs/bake.sh.
## Run: godot --headless --path godot -s res://tools/bake_cliffs.gd   (after changing data/cliff_look.json rock.shape or an island's ground)
## The skin follows the ground (PlotField.height_raw) and is pushed out of it in blocks: two sizes of cells, each block standing out by
## its own amount, with cracks between. Where a lower block stands out further than the one above there is a ledge. Where the ground is
## not steep, or is terraced, the skin sinks into the ground. The result: {"tiles": [ArrayMesh], "foot": spots for fallen stones,
## "ledge": spots for shrubs}. In each point's colour: red = how open it is (0 deep in a crack), green = the block's own tone.

var S := {}
var big := FastNoiseLite.new()
var big_edge := FastNoiseLite.new()
var small := FastNoiseLite.new()
var warp := FastNoiseLite.new()


func _init() -> void:
	S = JSON.parse_string(FileAccess.get_file_as_string("res://data/cliff_look.json")).rock.shape
	PlotField.land = "island"
	PlotField.hill = true
	PlotField.keep_heights = false
	Island.reset()
	Island.only_home = false
	Island.ready()
	for q in [[big, FastNoiseLite.RETURN_CELL_VALUE, 0], [big_edge, FastNoiseLite.RETURN_DISTANCE2_SUB, 0], [small, FastNoiseLite.RETURN_CELL_VALUE, 5]]:
		var n: FastNoiseLite = q[0]
		n.noise_type = FastNoiseLite.TYPE_CELLULAR
		n.seed = int(S.seed) + int(q[2])
		n.frequency = 1.0
		n.fractal_type = FastNoiseLite.FRACTAL_NONE
		n.cellular_return_type = q[1]
		n.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
		n.cellular_jitter = 0.8
	warp.seed = int(S.seed) + 9
	warp.frequency = 0.11
	warp.fractal_type = FastNoiseLite.FRACTAL_NONE
	DirAccess.make_dir_recursive_absolute("res://kit/cliffs")
	for i in Island.isles.size():
		if OS.get_cmdline_user_args().is_empty() or OS.get_cmdline_user_args().has(str(Island.isles[i].name)):   # -- capraia: only that one
			_isle(i)
	quit()


func _y(x: float, z: float) -> float:
	return PlotField.height_raw(x, z)


func _isle(i: int) -> void:
	var t0 := Time.get_ticks_msec()
	var o: Dictionary = Island.isles[i]
	var at: Vector2 = o.at
	var half: float = o.half
	var c := float(S.cell)
	var tile := float(S.tile)
	var per := int(tile / c)
	var out := {"tiles": [], "foot": PackedVector3Array(), "ledge": PackedVector3Array()}
	var tris := 0
	var x0 := at.x - half
	while x0 < at.x + half:
		var z0 := at.y - half
		while z0 < at.y + half:
			tris += _tile(out, x0, z0, per, c)
			z0 += tile
		x0 += tile
	var r := Resource.new()
	r.set_meta("skin", out)
	ResourceSaver.save(r, "res://kit/cliffs/%s_blocks.res" % str(o.name), ResourceSaver.FLAG_COMPRESS)
	print("%s: %d tiles, %d triangles, %d foot spots, %d ledges, %d ms" % [o.name, out.tiles.size(), tris, out.foot.size(), out.ledge.size(), Time.get_ticks_msec() - t0])


## How far out the rock stands at a place of the cliff, and how open it is there: x metres, y 0 to 1, z the block's tone.
func _rock(p: Vector3) -> Vector3:
	var q := p + Vector3(warp.get_noise_3dv(p), warp.get_noise_3dv(p + Vector3(40, 0, 0)) * 0.7, warp.get_noise_3dv(p + Vector3(0, 0, 40))) * 1.6
	var b := q / Vector3(S.big[0], S.big[1], S.big[0])
	var s := q / Vector3(S.small[0], S.small[1], S.small[0])
	var bv := big.get_noise_3dv(b) * 0.5 + 0.5
	var sv := small.get_noise_3dv(s) * 0.5 + 0.5
	# ledges: within each band of height the rock leans out as it goes up (so its face stands upright), then steps back level;
	# every big block has its bands at heights of its own, so no ledge runs on for long
	var H := float(S.ledge[0]) * lerpf(0.75, 1.3, bv)
	var fr := fposmod(q.y / H + bv * 5.0, 1.0)
	var step := (fr / 0.86 if fr < 0.86 else (1.0 - fr) / 0.14) * float(S.ledge[1])
	var edge := clampf((big_edge.get_noise_3dv(b) + 1.0) / float(S.split_wide), 0.0, 1.0)     # 0 in the crack, 1 clear of it
	var slant := (warp.get_noise_3dv(q * 1.7 + Vector3(bv * 90.0, 0, 0))) * float(S.slant)
	var d := step + bv * float(S.big[2]) + sv * float(S.small[2]) * edge + slant + warp.get_noise_3dv(p * 7.0) * float(S.rough) - (1.0 - edge) * float(S.split)
	return Vector3(d, edge, sv * 0.5 + bv * 0.5)


func _tile(out: Dictionary, x0: float, z0: float, per: int, c: float) -> int:
	# a quick look first: is there any steep ground here
	var any := false
	var k := 0.0
	while k <= per * c and not any:
		var m := 0.0
		while m <= per * c:
			if _steep(x0 + k, z0 + m).w > float(S.steep[0]) and _y(x0 + k, z0 + m) > float(S.deepest):
				any = true
				break
			m += 2.0
		k += 2.0
	if not any:
		return 0
	var w := per + 3                                          # one point more all round, for the slopes
	var pos := PackedVector3Array()
	var col := PackedColorArray()
	var use := PackedFloat32Array()
	for iz in w:
		for ix in w:
			var x := x0 + (ix - 1) * c
			var z := z0 + (iz - 1) * c
			var y := _y(x, z)
			var g := _steep(x, z)
			var want := smoothstep(float(S.steep[0]), float(S.steep[1]), g.w + warp.get_noise_2d(x * 2.2, z * 2.2) * 0.05)
			if want > 0.0 and (y < float(S.deepest) or _terraced(x, z)):
				want = 0.0
			use.append(want)
			if want <= 0.0:
				pos.append(Vector3(x, y - 0.5, z))
				col.append(Color(1, 0.5, 0))
				continue
			var n := Vector3(g.x, g.y, g.z)
			var r := _rock(Vector3(x, y, z))
			var d := lerpf(-0.5, maxf(0.05, r.x * lerpf(0.55, 1.0, smoothstep(0.25, 0.5, g.w)) + 0.12), want)
			pos.append(Vector3(x, y, z) + n * d)
			col.append(Color(lerpf(1.0, r.y, want), r.z, want))
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var cl := PackedColorArray()
	var idx := PackedInt32Array()
	var own := {}
	for iz in range(1, per + 1):
		for ix in range(1, per + 1):
			var a := iz * w + ix
			var q := [a, a + 1, a + w + 1, a + w]
			if maxf(maxf(use[q[0]], use[q[1]]), maxf(use[q[2]], use[q[3]])) <= 0.0:
				continue
			for t in q:
				if not own.has(t):
					own[t] = v.size()
					v.append(pos[t])
					nr.append((pos[t - w] - pos[t + w]).cross(pos[t - 1] - pos[t + 1]).normalized())
					if nr[-1].y < 0.0:
						nr[-1] = -nr[-1]
					cl.append(col[t])
			# the shorter way across the square follows the rock better
			if pos[q[0]].distance_squared_to(pos[q[2]]) < pos[q[1]].distance_squared_to(pos[q[3]]):
				idx.append_array([own[q[0]], own[q[1]], own[q[2]], own[q[0]], own[q[2]], own[q[3]]])
			else:
				idx.append_array([own[q[0]], own[q[1]], own[q[3]], own[q[1]], own[q[2]], own[q[3]]])
			_spots(out, pos, use, a, w)
	if idx.is_empty():
		return 0
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = v
	A[Mesh.ARRAY_NORMAL] = nr
	A[Mesh.ARRAY_COLOR] = cl
	A[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	out.tiles.append(am)
	return idx.size() / 3


## Level ledges big enough for a shrub, and the foot of the rock, where broken stones lie.
func _spots(out: Dictionary, pos: PackedVector3Array, use: PackedFloat32Array, a: int, w: int) -> void:
	var p := pos[a]
	var h := hash([int(roundf(p.x * 10.0)), int(roundf(p.z * 10.0))])
	if use[a] > 0.9 and h % 100 < 22 and p.y > 2.5:
		var up := (pos[a + w] - p).cross(pos[a + 1] - p).normalized()
		if absf(up.y) > 0.86:
			out.ledge.append(p)
	elif use[a] > 0.03 and use[a] < 0.35 and h % 100 < 12 and p.y > 0.6:
		var g := _steep(p.x, p.z)
		if _steep(p.x - g.x * 4.0, p.z - g.z * 4.0).w > g.w + 0.04:       # steeper above: this is the foot, not the brow
			out.foot.append(Vector3(p.x, _y(p.x, p.z), p.z))


## The way out of the ground here (x, y, z) and its steepness (w), over a couple of metres.
func _steep(x: float, z: float) -> Vector4:
	var e := 1.25
	var n := Vector3(_y(x - e, z) - _y(x + e, z), 2.0 * e, _y(x, z - e) - _y(x, z + e)).normalized()
	return Vector4(n.x, n.y, n.z, 1.0 - n.y)


func _terraced(x: float, z: float) -> bool:
	var r := float(S.terrace_clear)
	for d in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
		if PlotField.valley_parts(x + d.x, z + d.y).y > 0.02:
			return true
	return false
