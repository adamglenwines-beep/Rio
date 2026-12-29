extends RefCounted
## BOOK3 (29 Dec 2026): the hand that draws for the town's book. It is given how far off everything is and what colour it is painted (no light, no shadow), and answers with pen strokes: lines where forms end,
## a few where they bend or change colour, hatching on the side away from a light of its own, small curls for leaves, level strokes for the sea, and white paper everywhere else. Nothing is a filtered picture:
## a drawing IS its strokes, on the page (mesh) as in the printed book (pdf). It asks nothing of the game and runs beside it (book_art.gd); `stop` breaks it off.
##
## A drawing: {"w": 1200, "h": 800, "ends": PackedInt32Array (where each stroke's points end), "p": PackedVector2Array (points), "t": PackedFloat32Array (how thick the pen is there)}

const WIDE := 1200.0                       # a drawing's own measure

var W := 0
var H := 0
var U := 1.0                               # the pen's measure in dots of what was seen
var stop := [false]
var rng := RandomNumberGenerator.new()

var f := PackedFloat32Array()              # 1 / how far off (0 = the sky)
var rgb := PackedByteArray()               # colours, a little softened
var nx := PackedFloat32Array()             # which way each spot faces, as the eye has it
var ny := PackedFloat32Array()
var nz := PackedFloat32Array()
var up := PackedFloat32Array()             # how much it faces up
var st := PackedFloat32Array()             # how much nearer than what lies behind (an outline)
var kind := PackedByteArray()              # bits, below
var tone := PackedFloat32Array()
var dark := PackedFloat32Array()
var detail := PackedFloat32Array()         # where the hand goes into detail
var edge := PackedFloat32Array()           # 0 in the middle, 1 where the drawing runs out into the paper
var off := 1.0                             # how far off the thing itself is
var strokes := []                          # [points (dots), pen, wobble, longer at the ends]

const SKY := 1
const SEA := 2
const LEAF := 4
const ROOF := 8
const NEAR := 16                           # beside an outline
const SOIL := 32


## raw: what BookEye brought: for each dot its colour (4 bytes), then for each dot its depth (a float). V: {"eye", "aim", "lens", "near", "far", "w", "h", "fine": 1 for a thing, more for a whole town}
## {} = broken off, or nothing to be seen.
static func draw(raw: PackedByteArray, V: Dictionary, stop_ := [false]) -> Dictionary:
	var me := new()
	me.stop = stop_
	me.W = int(V.w)
	me.H = int(V.h)
	me.U = me.W / (850.0 * float(V.get("fine", 1.0)))
	me.rng.seed = hash([V.eye, V.aim])
	for step in [me._see.bind(raw, V), me._faces.bind(V), me._lines, me._shade.bind(V), me._hatching, me._leaves, me._tiles.bind(V), me._sea]:
		step.call()
		if stop_[0]:
			return {}
	return me._ink()


## Before anything is drawn: is the thing seen as well as the sums said? [why not ("" = it is), how good a view it is]. points: [place, how much it counts]; seen: how much of them there should be.
static func judge(raw: PackedByteArray, V: Dictionary, C: Dictionary) -> Array:
	var w := int(V.w)
	var h := int(V.h)
	var from := w * h * 4
	var a := (float(V.far) - float(V.near)) / (float(V.near) * float(V.far))
	var off: float = (V.aim as Vector3).distance_to(V.eye)
	var near := 0
	var some := 0
	var all := 0
	for y in range(int(h * 0.22), int(h * 0.8), 8):            # does something else stand before it?
		for x in range(int(w * 0.2), int(w * 0.8), 8):
			var z := 1.0 / (1.0 / float(V.far) + raw.decode_float(from + (y * w + x) * 4) * a)
			all += 1
			if z < off * float(C.before):
				near += 1
			if z < off * 0.72:
				some += 1
	if near > all * float(C.covered):
		return ["%d%% is covered" % (near * 100 / all), 0.0]
	var b := Basis.looking_at(V.aim - V.eye, Vector3.UP).inverse()
	var k := h * 0.5 / tan(deg_to_rad(float(V.lens)) * 0.5)
	var seen := 0.0
	var sum := 0.0
	var there := 0.0
	for p in V.points:
		sum += p[1]
		var q: Vector3 = b * (p[0] - V.eye)
		var x := int(w * 0.5 + q.x / -q.z * k)
		var y := int(h * 0.5 - q.y / -q.z * k)
		if q.z < -0.5 and x >= 0 and y >= 0 and x < w and y < h:
			var z := 1.0 / (1.0 / float(V.far) + raw.decode_float(from + (y * w + x) * 4) * a)
			if z > -q.z - (6.0 if V.town else 2.5):
				seen += p[1]
				if z < -q.z + maxf(8.0, off * 0.5):
					there += p[1]
	seen /= maxf(sum, 0.01)
	if seen < float(V.seen) * float(C.as_told):
		return ["only %d%% of it is seen, not %d%%" % [seen * 100.0, V.seen * 100.0], 0.0]
	if there < sum * float(C.there):
		return ["there is nothing there", 0.0]
	return ["", 1.0 + seen - 0.9 * some / all]


# ---------------------------------------------------------------- what is there

func _soft(img: Image, times: int) -> Image:
	for i in times:
		img.shrink_x2()
	img.resize(W, H, Image.INTERPOLATE_BILINEAR)
	return img


func _soften(a: PackedFloat32Array, times: int) -> PackedFloat32Array:
	return _soft(Image.create_from_data(W, H, false, Image.FORMAT_RF, a.to_byte_array()), times).get_data().to_float32_array()


func _soften_mask(a: PackedByteArray, times: int) -> PackedByteArray:       # (255 = yes; answers how much of the neighbourhood is, 0 to 255)
	return _soft(Image.create_from_data(W, H, false, Image.FORMAT_L8, a), times).get_data()


## Slow uneven patches, 0 to 1.
func _patches(cell: float, no: int) -> PackedFloat32Array:
	var r := RandomNumberGenerator.new()
	r.seed = no
	var w := ceili(W / cell) + 2
	var h := ceili(H / cell) + 2
	var a := PackedFloat32Array()
	for i in w * h:
		a.append(r.randf())
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RF, a.to_byte_array())
	img.resize(int(w * cell), int(h * cell), Image.INTERPOLATE_CUBIC)
	return img.get_region(Rect2i(int(cell * 0.5), int(cell * 0.5), W, H)).get_data().to_float32_array()


func _see(raw: PackedByteArray, V: Dictionary) -> void:
	var n := W * H
	var img := _soft(Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, raw.slice(0, n * 4)), 1)
	img.convert(Image.FORMAT_RGB8)
	rgb = img.get_data()
	var d := raw.slice(n * 4, n * 8).to_float32_array()
	f.resize(n)
	kind.resize(n)
	var near := float(V.near)
	var far := float(V.far)
	var a := (far - near) / (near * far)
	var b := 1.0 / far
	var px := 2.0 * tan(deg_to_rad(float(V.lens)) * 0.5) / H
	var to: Vector3 = (V.aim - V.eye).normalized()
	var right := to.cross(Vector3.UP).normalized()
	var over := right.cross(to)
	off = (V.aim as Vector3).distance_to(V.eye)
	var eye_y: float = V.eye.y
	var sea := PackedByteArray()
	sea.resize(n)
	var least := maxf(b * 1.02, 1.0 / 1450.0)
	for y in H:
		if stop[0]:
			return
		var hy := to.y - (y + 0.5 - H * 0.5) * px * over.y
		var i := y * W
		for x in W:
			var v := b + d[i] * a
			if d[i] <= 0.0 or v < least:
				f[i] = 1.0e-6
				kind[i] = SKY
			else:
				f[i] = v
				if eye_y + (hy + (x - W * 0.5) * px * right.y) / v < 0.35 and rgb[i * 3 + 2] > rgb[i * 3] * 1.12:
					sea[i] = 255
			i += 1
	sea = _soften_mask(sea, 2)
	for i in n:
		if sea[i] > 127 and kind[i] == 0:
			kind[i] = SEA
	detail = _patches(W / 9.0, 3)
	var fine := _patches(W / 26.0, 4)
	var e1 := _patches(W / 6.0, 9)
	var e2 := _patches(W / 20.0, 8)
	edge.resize(n)
	var across := PackedFloat32Array()
	for x in W:
		across.append(pow(absf((x + 0.5) / W - 0.5) * 2.0, 2.4))
	for y in H:
		var down := pow(absf((y + 0.5) / H - 0.5) * 2.0, 2.4)
		var i := y * W
		for x in W:
			detail[i] = detail[i] * 0.65 + fine[i] * 0.35
			edge[i] = across[x] + down + (e1[i] - 0.5) * 0.55 + (e2[i] - 0.5) * 0.22
			i += 1


## Which way everything faces: 1 / distance is even along a flat face, so its slope tells the face, and where it jumps something ends.
func _faces(V: Dictionary) -> void:
	var n := W * H
	for a in [nx, ny, nz, up, st]:
		a.resize(n)
	var px := 2.0 * tan(deg_to_rad(float(V.lens)) * 0.5) / H
	var to: Vector3 = (V.aim - V.eye).normalized()
	var right := to.cross(Vector3.UP).normalized()
	var over := right.cross(to)
	for y in range(1, H - 1):
		if stop[0]:
			return
		var Y := -(y + 0.5 - H * 0.5) * px
		var i := y * W + 1
		for x in range(1, W - 1):
			var v := f[i]
			var l := v - f[i - 1]
			var r := f[i + 1] - v
			var o := v - f[i - W]
			var u := f[i + W] - v
			st[i] = maxf(l - r, o - u) / v
			var a := (l if absf(l) < absf(r) else r) / (v * px)
			var b := -(o if absf(o) < absf(u) else u) / (v * px)
			var c := 1.0 - a * (x + 0.5 - W * 0.5) * px - b * Y
			var k := 1.0 / sqrt(a * a + b * b + c * c + 1.0e-12)
			nx[i] = -a * k
			ny[i] = -b * k
			nz[i] = c * k
			up[i] = nx[i] * right.y + ny[i] * over.y - nz[i] * to.y
			i += 1


# ---------------------------------------------------------------- the lines

func _lines() -> void:
	var n := W * H
	var bend := PackedFloat32Array()                           # where a form bends
	bend.resize(n)
	var hue := PackedFloat32Array()                            # where the colour changes
	hue.resize(n)
	var rough := PackedByteArray()
	rough.resize(n)
	var green := PackedByteArray()
	green.resize(n)
	var red := PackedByteArray()
	red.resize(n)
	for y in range(5, H - 5):
		if stop[0]:
			return
		var i := y * W + 5
		for x in range(5, W - 5):
			if kind[i] == 0:
				var c := i * 3
				var g := rgb[c + 1]
				if g > rgb[c] * 0.98 and g > rgb[c + 2] * 1.12:
					green[i] = 255
				elif rgb[c] > g * 1.18 and rgb[c] - g > 18:
					red[i] = 255
				var s := st[i] > 0.01 or st[i - 1] > 0.01 or st[i + 1] > 0.01 or st[i - W] > 0.01 or st[i + W] > 0.01
				if not s:
					var a := nx[i - 2] * nx[i + 2] + ny[i - 2] * ny[i + 2] + nz[i - 2] * nz[i + 2]
					var w2 := 2 * W
					var b := nx[i - w2] * nx[i + w2] + ny[i - w2] * ny[i + w2] + nz[i - w2] * nz[i + w2]
					bend[i] = 1.0 - minf(a, b)
				if st[i] > 0.012 or bend[i] > 0.25:
					rough[i] = 255
				var w6 := 6 * W
				hue[i] = maxi(maxi(absi(rgb[c - 6] - rgb[c + 6]), maxi(absi(rgb[c - 5] - rgb[c + 7]), absi(rgb[c - 4] - rgb[c + 8]))),
					maxi(absi(rgb[c - w6] - rgb[c + w6]), maxi(absi(rgb[c + 1 - w6] - rgb[c + 1 + w6]), absi(rgb[c + 2 - w6] - rgb[c + 2 + w6]))))
			i += 1
	rough = _soften_mask(rough, 3)
	var sx := _soften(nx, 3)                                   # leaves face every way; a green shutter faces one
	var sy := _soften(ny, 3)
	var sz := _soften(nz, 3)
	green = _soften_mask(green, 2)
	red = _soften_mask(red, 2)
	var leaf := PackedByteArray()
	leaf.resize(n)
	for i in n:
		if green[i] > 127 and rough[i] > 56 and sx[i] * sx[i] + sy[i] * sy[i] + sz[i] * sz[i] < 0.72:
			leaf[i] = 255
	leaf = _soften_mask(leaf, 2)
	for i in n:
		if kind[i] == 0:
			if leaf[i] > 115:
				kind[i] = LEAF
			elif red[i] > 140 and up[i] > 0.6 and up[i] < 0.985:
				kind[i] = ROOF | SOIL
			elif up[i] > 0.45:
				kind[i] = SOIL
	if stop[0]:
		return
	# where forms end
	var m := PackedByteArray()
	m.resize(n)
	var leaves := m.duplicate()
	var by := m.duplicate()                                    # (beside what is drawn already)
	for i in range(W, n - W):
		if st[i] > 0.05 and kind[i] & LEAF:
			leaves[i] = 1
		elif st[i] > 0.10 and not kind[i] & LEAF:
			m[i] = 1
			_mark(by, i)
	_follow(_thin(_closed(m)), 1.6, 7.0, 0.0, -1.0, 0.8, 0.4, true)
	m.fill(0)
	for i in range(W, n - W):
		if st[i] > 0.018 and not by[i] and not kind[i] & LEAF:
			m[i] = 1
	for i in range(W, n - W):
		if st[i] > 0.018:
			_mark(by, i)
	_follow(_thin(_closed(m)), 1.15, 9.0, 26.0, 0.42, 0.8, 0.5, true)
	m.fill(0)
	for i in range(W, n - W):
		if bend[i] > 0.22 and not by[i] and not kind[i] & LEAF and (bend[i] > 0.45 or not kind[i] & ROOF):
			m[i] = 1
	for i in range(W, n - W):
		if bend[i] > 0.22:
			_mark(by, i)
	_follow(_thin(m), 1.0, 11.0, 34.0, 0.5, 0.8, 0.5, true)
	m.fill(0)
	for i in range(W, n - W):
		if hue[i] > 69.0 and not by[i] and not kind[i] & (LEAF | ROOF):
			m[i] = 1
	_follow(_thin(m), 0.95, 8.0, 0.0, -1.0, 0.6, 0.5, false)
	_follow(_thin(leaves), 1.1, 5.0, 1.0e9, 0.55, 0.5, 0.5, false, 0.35)
	m.fill(0)                                                  # the horizon
	for i in range(W, n - W):
		if kind[i] & SKY and kind[i + W] & SEA:
			m[i] = 1
	_follow(m, 0.9, 10.0, 0.0, -1.0, 0.8, 0.5, false)


func _mark(m: PackedByteArray, i: int) -> void:
	m[i] = 1
	m[i - 1] = 1
	m[i + 1] = 1
	m[i - W] = 1
	m[i + W] = 1


## Small gaps filled: as wide as a dot.
func _closed(m: PackedByteArray) -> PackedByteArray:
	var o := m.duplicate()
	for i in range(W * 2 + 2, m.size() - W * 2 - 2):
		if m[i]:
			for k in [i - 1, i + 1, i - W, i + W, i - W - 1, i - W + 1, i + W - 1, i + W + 1]:
				if o[k]:
					continue
				if m[k - 1] and m[k + 1] or m[k - W] and m[k + W] or m[k - W - 1] and m[k + W + 1] or m[k - W + 1] and m[k + W - 1]:
					o[k] = 1
	return o


## Lines one dot wide (Zhang and Suen's way).
func _thin(m: PackedByteArray) -> PackedByteArray:
	var list := PackedInt32Array()
	for y in range(2, H - 2):
		for i in range(y * W + 2, y * W + W - 2):
			if m[i]:
				list.append(i)
	for x in W:                                                # (nothing in the border)
		for y in [0, 1, H - 2, H - 1]:
			m[y * W + x] = 0
	for y in H:
		for x in [0, 1, W - 2, W - 1]:
			m[y * W + x] = 0
	var again := true
	while again and not stop[0]:
		again = false
		for step in 2:
			var gone := PackedInt32Array()
			for i in list:
				if not m[i]:
					continue
				var p2 := m[i - W]
				var p3 := m[i - W + 1]
				var p4 := m[i + 1]
				var p5 := m[i + W + 1]
				var p6 := m[i + W]
				var p7 := m[i + W - 1]
				var p8 := m[i - 1]
				var p9 := m[i - W - 1]
				var b := p2 + p3 + p4 + p5 + p6 + p7 + p8 + p9
				if b < 2 or b > 6:
					continue
				var a := int(p3 > p2) + int(p4 > p3) + int(p5 > p4) + int(p6 > p5) + int(p7 > p6) + int(p8 > p7) + int(p9 > p8) + int(p2 > p9)
				if a != 1:
					continue
				if step == 0 and (p2 & p4 & p6 or p4 & p6 & p8) or step == 1 and (p2 & p4 & p8 or p2 & p6 & p8):
					continue
				gone.append(i)
			for i in gone:
				m[i] = 0
			again = again or not gone.is_empty()
		var left := PackedInt32Array()
		for i in list:
			if m[i]:
				left.append(i)
		list = left
	return m


## The lines followed from end to end, straight on where they cross; each becomes a stroke. least: shorter ones are left out (pen's measure); sure: from this length on it is always drawn, below only where the hand
## goes into detail (`where`). jump: but always where something ends that much before what lies behind.
func _follow(m: PackedByteArray, pen: float, least: float, sure: float, where: float, eps: float, wobble: float, over: bool, jump := 9.0) -> void:
	var ends := PackedInt32Array()
	var rest := PackedInt32Array()
	for i in range(W * 2, m.size() - W * 2):
		if m[i]:
			var n := m[i - 1] + m[i + 1] + m[i - W] + m[i + W] + m[i - W - 1] + m[i - W + 1] + m[i + W - 1] + m[i + W + 1]
			if n == 1:
				ends.append(i)
			else:
				rest.append(i)
	ends.append_array(rest)
	for i in ends:
		if stop[0]:
			return
		if not m[i]:
			continue
		m[i] = 0
		var a := _walk(m, i, Vector2.ZERO)
		var way := Vector2.ZERO
		if a.size() > 1:
			way = a[0] - a[mini(5, a.size() - 1)]
		var b := _walk(m, i, way)
		b.reverse()
		b.remove_at(b.size() - 1)
		b.append_array(a)
		if b.size() < least * U:
			continue
		if where >= 0.0 and b.size() <= sure * U:
			var q := b[b.size() / 2]
			var at := int(q.y) * W + int(q.x)
			if detail[at] <= where and (jump > 8.0 or maxf(maxf(st[at], maxf(st[at - 1], st[at + 1])), maxf(st[at - W], st[at + W])) < jump):
				continue
		strokes.append([_simple(_even(b), eps * U), pen, wobble, over])


const ROUND: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]


func _walk(m: PackedByteArray, from: int, way: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(from % W, from / W)])
	var i := from
	while true:
		var best := -1
		var most := -9.0
		for d in ROUND:
			var k := i + d.y * W + d.x
			if m[k]:
				var good := 0.0
				if way != Vector2.ZERO:
					good = way.dot(d) / (way.length() * Vector2(d).length())
				if d.x != 0 and d.y != 0:
					good -= 0.05
				if good > most:
					most = good
					best = k
		if best < 0 or most < 0.2 and out.size() > 4 and way != Vector2.ZERO:
			break
		i = best
		m[i] = 0
		out.append(Vector2(i % W, i / W))
		way = out[-1] - out[maxi(0, out.size() - 6)]
	return out


## The dots' steps smoothed away.
static func _even(p: PackedVector2Array) -> PackedVector2Array:
	var n := p.size()
	if n < 5:
		return p
	var o := PackedVector2Array()
	o.append(p[0])
	for i in range(1, n - 1):
		var s := Vector2.ZERO
		for k in range(i - 3, i + 4):
			s += p[clampi(k, 0, n - 1)]
		o.append(s / 7.0)
	o.append(p[n - 1])
	return o


static func _simple(p: PackedVector2Array, eps: float) -> PackedVector2Array:
	if p.size() < 3:
		return p
	var keep := PackedByteArray()
	keep.resize(p.size())
	keep[0] = 1
	keep[-1] = 1
	var todo := [Vector2i(0, p.size() - 1)]
	while not todo.is_empty():
		var t: Vector2i = todo.pop_back()
		var most := eps
		var at := -1
		var a := p[t.x]
		var d := p[t.y] - a
		var l := d.length()
		for i in range(t.x + 1, t.y):
			var q := p[i] - a
			var far := absf(d.cross(q)) / l if l > 0.001 else q.length()
			if far > most:
				most = far
				at = i
		if at > 0:
			keep[at] = 1
			todo.append(Vector2i(t.x, at))
			todo.append(Vector2i(at, t.y))
	var o := PackedVector2Array()
	for i in p.size():
		if keep[i]:
			o.append(p[i])
	return o


# ---------------------------------------------------------------- shade

func _shade(V: Dictionary) -> void:
	var n := W * H
	var px := 2.0 * tan(deg_to_rad(float(V.lens)) * 0.5) / H
	tone.resize(n)
	dark.resize(n)
	# the light comes over the left or the right shoulder, whichever shows more of the thing
	var L := Vector3(0.62, 0.55, 0.56).normalized()
	var sum := [0.0, 0.0]
	for y in range(int(H * 0.2), int(H * 0.8), 4):
		for x in range(int(W * 0.2), int(W * 0.8), 4):
			var i := y * W + x
			if kind[i] == 0:
				sum[0] += maxf(0.0, -nx[i] * L.x + ny[i] * L.y + nz[i] * L.z)
				sum[1] += maxf(0.0, nx[i] * L.x + ny[i] * L.y + nz[i] * L.z)
	if sum[0] >= sum[1] * 0.97:
		L.x = -L.x
	var lum := PackedFloat32Array()
	lum.resize(n)
	for i in n:
		lum[i] = (rgb[i * 3] * 0.3 + rgb[i * 3 + 1] * 0.59 + rgb[i * 3 + 2] * 0.11) / 255.0
	var round_ := _soften(lum, 5 if U > 1.08 else 4)
	for y in range(2, H - 2):
		if stop[0]:
			return
		var i := y * W + 2
		for x in range(2, W - 2):
			var k := kind[i]
			if k & (SKY | SEA) == 0:
				var lit := maxf(0.0, nx[i] * L.x + ny[i] * L.y + nz[i] * L.z)
				if k & LEAF:
					tone[i] = 0.30 + 0.70 * maxf(0.0, 1.0 - lit * 1.2)
				elif k & SOIL:
					tone[i] = minf(1.0, (1.0 - lit) * 1.1) * (0.75 if k & ROOF else 0.62)
				else:
					var t := minf(1.0, (1.0 - lit) * 1.1)
					var z := 1.0 / f[i]                        # under eaves: something nearer, a little above
					var by := 0.16 * f[i] / px
					for s in range(1, 7):
						var up_ := mini(40, maxi(1, int(by * s)))
						if up_ > y:
							break
						var near := z - 1.0 / f[i - up_ * W]
						if near > 0.12 and near < 2.2:
							t += 0.067
					tone[i] = minf(1.0, t)
					dark[i] = clampf(maxf((round_[i] - lum[i] - 0.05) / 0.10, (0.15 - lum[i]) / 0.08), 0.0, 1.0)
			i += 1
	tone = _soften(tone, 1)
	dark = _soften(dark, 1)


func _hatching() -> void:
	var walls := tone.duplicate()
	for i in walls.size():
		if kind[i] & LEAF:
			walls[i] = walls[i] * 0.62 if walls[i] > 0.86 else 0.0
	var a := deg_to_rad(-54.0)
	_hatch(walls, a, 6.4, 0.50, 0.8, 4.5)
	_hatch(walls, a + deg_to_rad(68.0), 6.8, 0.80, 0.75, 4.5)
	_hatch(dark, deg_to_rad(-86.0), 2.9, 0.45, 0.85, 2.5)


## Strokes side by side at an angle wherever it is darker than `thr`, broken now and then, none over the edge of a form.
func _hatch(T: PackedFloat32Array, angle: float, gap: float, thr: float, pen: float, least: float) -> void:
	var R := Vector2(W, H).length() * 0.5
	var mid := Vector2(W, H) * 0.5
	var across := Vector2(-sin(angle), cos(angle))
	var o := -R
	while o < R and not stop[0]:
		o += gap * U * rng.randf_range(0.75, 1.3)
		var d := Vector2.from_angle(angle + rng.randf_range(-0.045, 0.045))
		var c := mid + across * o
		var bend := rng.randf_range(-0.6, 0.6) * 0.04
		var t0 := thr + rng.randf_range(-0.05, 0.05)
		var lim := rng.randf_range(0.62, 1.0)
		var s := -R
		var on := false
		var a := Vector2.ZERO
		var b := Vector2.ZERO
		var from := 0.0
		var long := 0.0
		var deep := 0.0
		while s < R:
			var q := c + d * s
			var ok := false
			if q.x >= 0.0 and q.y >= 0.0 and q.x < W and q.y < H:
				var i := int(q.y) * W + int(q.x)
				ok = T[i] > t0 and edge[i] < lim
				if ok:
					if on and absf(f[i] - deep) > deep * 0.06:
						ok = false
					else:
						if not on:
							on = true
							a = q
							from = s
							long = rng.randf_range(26.0, 70.0) * U
						b = q
						deep = f[i]
						if s - from > long:
							ok = false
			if not ok and on:
				var l := a.distance_to(b)
				if l > least * U:
					strokes.append([PackedVector2Array([a, (a + b) * 0.5 + d.orthogonal() * bend * l, b]), pen, 0.25, false])
				s += rng.randf_range(1.5, 4.0) * U
				on = false
				lim = rng.randf_range(0.62, 1.0)
			s += 1.5


## Leaves: small open curls, more of them on the shaded side.
func _leaves() -> void:
	var cell := 6.2 * U
	for gy in int(H / cell):
		for gx in int(W / cell):
			var q := Vector2(gx + rng.randf(), gy + rng.randf()) * cell
			var i := int(q.y) * W + int(q.x)
			var a := rng.randf_range(0.6, 1.0)
			var b := rng.randf_range(0.28, 0.95)
			if not kind[i] & LEAF or edge[i] > a or tone[i] < b:
				continue
			var r := rng.randf_range(2.2, 4.2) * U
			var from := rng.randf_range(-0.7, 0.9)
			var turn := rng.randf_range(2.2, 3.6)
			var p := PackedVector2Array()
			for k in 6:
				p.append(q + Vector2(cos(from + turn * k / 5.0) * 1.15, sin(from + turn * k / 5.0) * 0.85) * r)
			strokes.append([p, 0.8, 0.15, false])


## Tiles: a few strokes down the roofs, in patches.
func _tiles(V: Dictionary) -> void:
	var px := 2.0 * tan(deg_to_rad(float(V.lens)) * 0.5) / H
	var to: Vector3 = (V.aim - V.eye).normalized()
	var right := to.cross(Vector3.UP).normalized()
	var over := right.cross(to)
	var sky := Vector3(right.y, over.y, -to.y)
	for n in 1300 * (2 if float(V.get("fine", 1.0)) > 1.2 else 1):
		var q := Vector2(rng.randf_range(3.0, W - 4.0), rng.randf_range(3.0, H - 4.0))
		var share := rng.randf_range(0.5, 1.0)
		var i := int(q.y) * W + int(q.x)
		if not kind[i] & ROOF or detail[i] < 0.5 or edge[i] > 0.9:
			continue
		var z := 1.0 / f[i]
		var N := Vector3(nx[i], ny[i], nz[i])
		var down := -(sky - N * up[i]).normalized()
		var at := Vector3((q.x - W * 0.5) * px, -(q.y - H * 0.5) * px, -1.0) * z + down * minf(1.1, 16.0 * U * z * px) * share
		var b := Vector2(at.x / -at.z / px + W * 0.5, at.y / at.z / px + H * 0.5)
		if b.x >= 0.0 and b.y >= 0.0 and b.x < W and b.y < H and kind[int(b.y) * W + int(b.x)] & ROOF and b.distance_to(q) > 3.0 * U:
			strokes.append([PackedVector2Array([q, b]), 0.8, 0.2, false])


## The sea: level strokes, closer near the shore and round what stands in it.
func _sea() -> void:
	var m := PackedByteArray()
	m.resize(W * H)
	for i in m.size():
		m[i] = 0 if kind[i] & SEA else 255
	m = _soften_mask(m, 4)
	var y := 0.0
	while true:
		y += (4.6 + y / H * 8.0) * U * rng.randf_range(0.7, 1.3)
		if y >= H - 2:
			break
		var x := rng.randf_range(0.0, 40.0)
		while x < W - 3:
			var l := rng.randf_range(8.0, 40.0) * U
			var i := int(y) * W + mini(W - 1, int(x + l * 0.5))
			var by := m[i] / 255.0
			var often := 0.05 + (0.42 * (1.0 - absf(by - 0.35)) if by > 0.02 else 0.0) + 0.9 * maxf(0.0, detail[i] - 0.52)
			var go := rng.randf() < often
			var end := minf(W - 2.0, x + l)
			var q := x
			while go and q < end:
				go = kind[int(y) * W + int(q)] & SEA != 0
				q += 2.0
			if go and end - x > 7.0:
				strokes.append([PackedVector2Array([Vector2(x, y), Vector2((x + end) * 0.5, y + rng.randf_range(-0.8, 0.8) * U), Vector2(end, y + rng.randf_range(-0.5, 0.5))]), 0.85, 0.35, false])
			x += l + rng.randf_range(4.0, 34.0) * U


# ---------------------------------------------------------------- the pen on the paper

## The strokes as a hand makes them: not quite straight, lighter where they begin and end, thinner further off, and running out towards the edge of the drawing.
func _ink() -> Dictionary:
	var k := WIDE / W
	var P := PackedVector2Array()
	var T := PackedFloat32Array()
	var E := PackedInt32Array()
	for s in strokes:
		if stop[0]:
			return {}
		var p: PackedVector2Array = s[0]
		var cum := PackedFloat32Array([0.0])
		for i in range(1, p.size()):
			cum.append(cum[-1] + p[i].distance_to(p[i - 1]))
		var L := cum[-1]
		if L < 2.0:
			continue
		var n := maxi(2, int(L / (5.0 * U)) + 1)
		var q := PackedVector2Array()
		var g := 1
		for i in n:
			var at := L * i / (n - 1)
			while g < p.size() - 1 and cum[g] < at:
				g += 1
			q.append(p[g - 1].lerp(p[g], clampf((at - cum[g - 1]) / maxf(0.001, cum[g] - cum[g - 1]), 0.0, 1.0)))
		if s[3] and L > 18.0 * U:                              # a little too long at the ends
			q[0] += (q[0] - q[1]).normalized() * rng.randf_range(0.0, 1.8) * U
			q[n - 1] += (q[n - 1] - q[n - 2]).normalized() * rng.randf_range(0.0, 2.2) * U
		var ph := rng.randf_range(0.0, 9.0)
		var fr := rng.randf_range(0.05, 0.09) / U
		var soft := rng.randf_range(-0.12, 0.12)
		var run := []                                          # what of it is on the paper
		for i in n:
			var at := L * i / (n - 1)
			var side := (q[mini(i + 1, n - 1)] - q[maxi(i - 1, 0)]).normalized().orthogonal()
			var v := q[i] + side * (sin(at * fr * 2.0 + ph) * 0.6 + sin(at * fr * 5.3 + ph * 2.0) * 0.4) * float(s[2]) * U
			var c := clampi(int(v.y), 0, H - 1) * W + clampi(int(v.x), 0, W - 1)
			var fade := clampf((1.02 - edge[c] - soft) / 0.40, 0.0, 1.0)
			if fade <= 0.03:
				_put(run, P, T, E)
				run = []
				continue
			var press := minf(1.0, minf(at / (7.0 * U) + 0.45, (L - at) / (9.0 * U) + 0.3)) * (1.0 + 0.12 * sin(at * fr * 3.0 + ph))
			var far := pow(clampf(1.0 / (f[c] * off), 1.0, 8.0), -0.35)
			run.append([v * k, float(s[1]) * U * k * press * far * (0.45 + 0.55 * fade)])
		_put(run, P, T, E)
	return _trimmed({"w": int(WIDE), "h": roundi(H * k), "ends": E, "p": P, "t": T})


## Empty paper over and under it is cut away (a stray stroke far from all the others too).
static func _trimmed(art: Dictionary) -> Dictionary:
	if art.p.is_empty():
		return art
	var Y := PackedFloat32Array()
	for p: Vector2 in art.p:
		Y.append(p.y)
	Y.sort()
	var top := maxf(0.0, Y[int(Y.size() * 0.004)] - 14.0)
	var foot := minf(art.h, Y[int((Y.size() - 1) * 0.996)] + 14.0)
	if foot - top < 420.0:
		return art
	var P := PackedVector2Array()
	var T := PackedFloat32Array()
	var E := PackedInt32Array()
	var from := 0
	for e: int in art.ends:
		var inside := true
		for i in range(from, e):
			inside = inside and art.p[i].y >= top - 4.0 and art.p[i].y <= foot + 4.0
		if inside:
			for i in range(from, e):
				P.append(art.p[i] - Vector2(0, top))
				T.append(art.t[i])
			E.append(P.size())
		from = e
	return {"w": art.w, "h": roundi(foot - top), "ends": E, "p": P, "t": T}


static func _put(run: Array, P: PackedVector2Array, T: PackedFloat32Array, E: PackedInt32Array) -> void:
	if run.size() < 2:
		return
	for r in run:
		P.append(r[0])
		T.append(r[1])
	E.append(P.size())


# ---------------------------------------------------------------- kept as a file

const MARK := 0x344E4550                    # "PEN4"

## Small: places in sixteenths, thickness in thirty-seconds, packed. A drawing takes 25 to 60 kB.
static func pack(art: Dictionary) -> PackedByteArray:
	var n: int = art.p.size()
	var m: int = art.ends.size()
	var b := PackedByteArray()
	b.resize(8 + m * 2 + n * 5)
	b.encode_u16(0, art.w)
	b.encode_u16(2, art.h)
	b.encode_u32(4, m)
	var at := 8
	var from := 0
	for e in art.ends:
		b.encode_u16(at, e - from)
		from = e
		at += 2
	for i in n:
		b.encode_u16(at, clampi(roundi((art.p[i].x + 64.0) * 16.0), 0, 65535))
		b.encode_u16(at + n * 2, clampi(roundi((art.p[i].y + 64.0) * 16.0), 0, 65535))
		b[8 + m * 2 + n * 4 + i] = clampi(roundi(art.t[i] * 32.0), 1, 255)
		at += 2
	var small := b.compress(FileAccess.COMPRESSION_ZSTD)
	var out := PackedByteArray()
	out.resize(16)
	out.encode_u32(0, MARK)
	out.encode_u32(4, b.size())
	out.encode_u32(8, hash(small))
	out.encode_u16(12, art.w)
	out.encode_u16(14, art.h)
	out.append_array(small)
	return out


## How wide and high it is, from its file's first words (0, 0: it is no drawing).
static func size_of(first: PackedByteArray) -> Vector2:
	if first.size() < 16 or first.decode_u32(0) != MARK:
		return Vector2.ZERO
	return Vector2(first.decode_u16(12), first.decode_u16(14))


## {} = it is not a whole drawing.
static func unpack(d: PackedByteArray) -> Dictionary:
	if d.size() < 20 or d.decode_u32(0) != MARK:
		return {}
	var small := d.slice(16)
	var size := d.decode_u32(4)
	if hash(small) != d.decode_u32(8) or size > 20000000:
		return {}
	var b := small.decompress(size, FileAccess.COMPRESSION_ZSTD)
	if b.size() != size or size < 8:
		return {}
	var m := b.decode_u32(4)
	var E := PackedInt32Array()
	var at := 8
	var n := 0
	for i in m:
		n += b.decode_u16(at)
		E.append(n)
		at += 2
	if 8 + m * 2 + n * 5 != size:
		return {}
	var P := PackedVector2Array()
	var T := PackedFloat32Array()
	for i in n:
		P.append(Vector2(b.decode_u16(at + i * 2) / 16.0 - 64.0, b.decode_u16(at + n * 2 + i * 2) / 16.0 - 64.0))
		T.append(b[at + n * 4 + i] / 32.0)
	return {"w": b.decode_u16(0), "h": b.decode_u16(2), "ends": E, "p": P, "t": T}


# ---------------------------------------------------------------- shown

## The two sides of a stroke: [left, right] of each of its points, `more` further out.
static func _sides(art: Dictionary, from: int, to: int, more := 0.0) -> Array:
	var P: PackedVector2Array = art.p
	var T: PackedFloat32Array = art.t
	var l := PackedVector2Array()
	var r := PackedVector2Array()
	for i in range(from, to):
		var side := (P[mini(i + 1, to - 1)] - P[maxi(i - 1, from)]).normalized().orthogonal() * (T[i] * 0.5 + more)
		l.append(P[i] + side)
		r.append(P[i] - side)
	return [l, r]


## As triangles for the page: the ink, and half a dot of softness on both sides (dot: how many of the drawing's own measures one dot of the screen is; bold: a screen is coarser than print, so the pen is
## a little broader there). [points, colours, indices]
static func shape(art: Dictionary, ink: Color, dot: float, bold := 1.0) -> Array:
	if bold != 1.0:
		art = art.duplicate()
		var broad: PackedFloat32Array = art.t.duplicate()
		for i in broad.size():
			broad[i] *= bold
		art.t = broad
	var V := PackedVector2Array()
	var C := PackedColorArray()
	var I := PackedInt32Array()
	var none := Color(ink, 0.0)
	var from := 0
	for e: int in art.ends:
		var a := _sides(art, from, e, dot * 0.5)
		var b := _sides(art, from, e, -dot * 0.5)
		for i in e - from:
			var t: float = art.t[from + i]
			var full := ink if t > dot else Color(ink, ink.a * t / dot)     # (thinner than a dot: paler)
			var at := V.size()
			V.append_array([a[0][i], b[0][i] if t > dot else art.p[from + i], b[1][i] if t > dot else art.p[from + i], a[1][i]])
			C.append_array([none, full, full, none])
			if i > 0:
				for k in 3:
					I.append_array([at - 4 + k, at - 3 + k, at + k, at + k, at - 3 + k, at + 1 + k])
		from = e
	return [V, C, I]


## As the words of a PDF: each stroke a filled shape. (y goes up there)
static func pdf(art: Dictionary) -> String:
	var o := PackedStringArray()
	var from := 0
	var h := float(art.h)
	for e: int in art.ends:
		var s := _sides(art, from, e)
		var r: PackedVector2Array = s[1]
		r.reverse()
		var all: PackedVector2Array = s[0]
		all.append_array(r)
		var one := PackedStringArray()
		for i in all.size():
			one.append("%.1f %.1f %s" % [all[i].x, h - all[i].y, "m" if i == 0 else "l"])
		one.append("f")
		o.append(" ".join(one))
		from = e
	return "\n".join(o)
