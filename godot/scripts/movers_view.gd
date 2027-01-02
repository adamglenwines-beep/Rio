class_name MoversView
extends Node3D
## Follow-on D (v1.154): draws the movers (Movers has the rules): people, mules and carts (made by tools/bake_people.gd), one
## MultiMesh for each moment of the walk. The day's trips are worked out again when the town changes (`dirty`) and the figures moved every frame from the hour of the day.

static var on := false                 # Menu: Movers (off by default until Adam has seen it); flag --movers

var field: PlotField
var dirty := true
var trips: Array = []
var _mm := {}                          # kind -> MultiMeshInstance3D
var build_ms := 0
var loads: CartLoads = null            # v1.339: what the carts carry, seen in them
var carts: CartLoads = null            # HC2: the dockhouse's sack trucks (hand_carts.gd)
var hands: HandLoads = null            # E2: and what the people carry, in their hands
var frame_us := 0                      # the last frame's update, in microseconds (for the report)


var _dim := []                         # Y8: [MultiMeshInstance3D, which one of it, how much of it is there]: who is not wholly there in this frame
var _by := {}                          # P2: [BeachHaulShow, "man" or "boy"] -> the frame in which it was last drawn walking from here
var walkers := {}                      # kind -> {"frames": the walk in 16 moments, then standing, "stride"}: "man", "woman", "mule", "cart", and each as "_far" and "_shade"


func _ready() -> void:
	Movers.ready()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--peopleshots="):
			_people_shots(a.trim_prefix("--peopleshots="))
	var people: Dictionary = (load("res://kit/people/people.res") as Resource).get_meta("people")
	people = people.merged((load("res://kit/people/mule.res") as Resource).get_meta("people"))
	people = people.merged((load("res://kit/people/cart.res") as Resource).get_meta("people"))
	CartLoads.ready_()
	loads = CartLoads.new()
	loads.name = "CartLoads"
	add_child(loads)
	carts = (load("res://scripts/hand_carts.gd") as GDScript).new()
	carts.name = "HandCarts"
	add_child(carts)
	var looks := {}
	for kind in people:                                  # "man", "woman", "mule" and "cart": in full, and "_far" with few triangles
		var m := ShaderMaterial.new()
		m.shader = load({"mule": "res://shaders/mule.gdshader", "cart": "res://shaders/cart.gdshader"}.get(kind, "res://shaders/people.gdshader"))
		m.set_shader_parameter("colour", load("res://kit/people/%s_c.webp" % kind))
		m.set_shader_parameter("bumps", load("res://kit/people/%s_n.webp" % kind))
		m.set_shader_parameter("woman", kind == "woman")
		walkers[kind] = {"frames": people[kind].frames, "stride": people[kind].stride, "far": true}
		walkers[kind + "_far"] = {"frames": people[kind].far, "stride": people[kind].stride}
		walkers[kind + "_shade"] = {"frames": people[kind].far, "stride": people[kind].stride}   # throws the near one's shadow
		looks[kind] = m
		looks[kind + "_far"] = m
		looks[kind + "_shade"] = m
	hands = HandLoads.new()
	hands.name = "HandLoads"
	hands.wait = false
	add_child(hands)
	pickers = PickerView.new()                                 # DEMO-TERRPICK: who picks at a terrace reaches out in a loop
	pickers.name = "Pickers"
	add_child(pickers)
	for kind in walkers:
		_mm[kind] = []
		_first[kind] = _row.size()
		for f in walkers[kind].frames.size():
			var mat: Material = looks[kind]
			_mm[kind].append(_drawn("%s_%d" % [kind, f], walkers[kind].frames[f], hands.dressed(mat, kind, f)))
			var mi: MultiMeshInstance3D = _mm[kind][-1]
			if walkers[kind].has("far"):                       # P1: in full only for the eye; its shadow comes from the light one
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif str(kind).ends_with("_shade"):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			_row.append(mi.multimesh)
			_shown.append(mi)
	_many.resize(_row.size())
	_had.resize(_row.size())
	_holds.resize(_row.size())
	_dots = float(Movers.cfg.get("far_step", 0.0012))
	_off_m = float(Movers.cfg.get("off_margin_m", 20.0))


# FPS2: the figures' meshes in one row (_first: where a kind's begin), how many of each are drawn in this picture and were in the last. What is drawn goes straight into them.
var _row: Array[MultiMesh] = []
var _first := {}
var _many := PackedInt32Array()
var _had := PackedInt32Array()
var _holds := PackedInt32Array()       # how many each has room for
var _more: Array = []                  # those for whom there was no room yet

## One more person, mule or cart to draw. A person far off is the light figure; one nearby is the full one, with the light
## one's shadow.
## seen: how much of it is there (Y8: somebody who fades in or out).
func _put(kind: String, f: int, where: Transform3D, look: Color, far: bool, seen := 1.0) -> void:
	if far:
		_put_in(int(_first[kind + "_far"]) + f, where, look, seen)
	else:
		_put_in(int(_first[kind]) + f, where, look, seen)
		_put_in(int(_first[kind + "_shade"]) + f, where, look, seen)


func _put_in(i: int, where: Transform3D, look: Color, seen := 1.0) -> void:
	var k := _many[i]
	if k >= _holds[i]:                                       # (there is always room for some more than in the last picture; when a whole crowd comes at once, more is made at the end: _all_put)
		_more.append([i, where, look, seen])
		return
	if seen < 1.0:
		_dim.append([_row[i], k, seen])
	_row[i].set_instance_transform(k, where)
	_row[i].set_instance_custom_data(k, look)
	_many[i] = k + 1


## Before a picture: room for twenty more of each than in the last one. (Making room empties a mesh, so it is done before anything is put into it.)
func _room_for_all() -> void:
	for i in _row.size():
		if _had[i] + 20 > _holds[i]:
			_holds[i] = _had[i] * 2 + 24
			_row[i].instance_count = _holds[i]
			for k in _holds[i]:
				_row[i].set_instance_color(k, Color.WHITE)
	_many.fill(0)


## After it: who is seen, and how many.
func _all_put() -> bool:
	if not _more.is_empty():
		var late := _more
		_more = []
		var grown := {}
		for q in late:
			grown[q[0]] = int(grown.get(q[0], 0)) + 1
		for i: int in grown:                                   # (making room empties a mesh: what is in it is put back)
			var is_in := _row[i].buffer
			_holds[i] = _many[i] + int(grown[i]) + 24
			_row[i].instance_count = _holds[i]
			var old := is_in.size()
			is_in.resize(_holds[i] * 20)                         # (place 12, tint 4, own numbers 4)
			for k in range(old, is_in.size(), 20):
				for c in range(k + 12, k + 16):
					is_in[c] = 1.0
			_row[i].buffer = is_in
		for q in late:
			_put_in(q[0], q[1], q[2], q[3])
	var any := false
	for i in _row.size():
		var n := _many[i]
		any = any or n > 0
		if n == _had[i]:
			continue
		if (n > 0) != (_had[i] > 0):
			_shown[i].visible = n > 0
		_row[i].visible_instance_count = n
		_had[i] = n
	return any


var _shown: Array[MultiMeshInstance3D] = []

## A walker of this kind: its meshes, and how far it goes in one turn of its walk. (tall_too: a live carrier's steps go by its height as well.)
func dress(w: Walker, tall_too: bool) -> void:
	w.near_i = int(_first[w.kind])
	w.shade_i = int(_first[w.kind + "_shade"])
	w.far_i = int(_first[w.kind + "_far"])
	w.frames = (walkers[w.kind].frames as Array).size() - 1
	w.stride = float(walkers[w.kind].stride) * (w.tall if tall_too else 1.0)


var guests_quick: Array[Walker] = []   # FPS2: the live carriers who only walk along (LiveView hands them over, each where it is now); the others are in `guests`
var _trips_of: Array = []
var _on_trips: Array[Walker] = []      # one for each of `trips`
var _pic := 0
var _view: Array[Plane] = []
var _cam_was := Transform3D.IDENTITY
var _turned := true                    # the camera has moved since the last picture
var _clock_was := 0.0
var _pace := 0.0                       # seconds on the game's clock since the last picture


func _walkers_of_trips() -> void:
	_trips_of = trips
	_on_trips.clear()
	for t in trips:
		var w := Walker.new()
		w.no = _on_trips.size()
		w.sort = t.kind
		w.folk = t.kind == "people"
		w.kind = str(t.who) if w.folk else str(t.kind)
		w.tall = float(t.tall) if w.folk else 1.0
		w.takes(t)
		w.aside = float(t.aside)
		w.step = float(t.step)
		w.look = t.look
		w.start = float(t.start)
		w.end = float(t.end)
		w.stay = float(t.stay)
		w.walks = Movers.go_of(t)                                 # DEMO-EFFORT3
		w.walks_home = Movers.home_of(t)
		w.out_e = t.get("out_e", Movers.EVEN)
		w.home_e = t.get("home_e", Movers.EVEN)
		w.why = {"gather": 1, "water": 2}.get(t.get("why"), 0)
		w.beat = float(t.get("beat", 0.0))
		w.n = int(t.get("n", 0))
		var g = t.get("good", t.get("looks"))
		w.good = str(g) if g != null else ""
		if w.good == "" and w.why == 0 and w.folk:
			w.n = 0
		dress(w, false)
		_on_trips.append(w)


## What the camera sees, and whether that has changed. Asked by LiveView too, which comes first in a picture.
func look_out() -> void:
	if _pic == Engine.get_process_frames():
		return
	_pic = Engine.get_process_frames()
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var t := cam.global_transform if cam != null else Transform3D.IDENTITY
	_turned = t != _cam_was or cam == null
	if _turned or _view.is_empty():
		_view = cam.get_frustum() if cam != null else ([] as Array[Plane])
	_cam_was = t
	_pace = absf(Coin.clock - _clock_was)
	_clock_was = Coin.clock


## Must this one be asked where it is, in this picture? (False: it is out of sight and stays so for some pictures yet, or it is so far off that its last place will do.) w.no: so that not all are asked at once.
func due(w: Walker) -> bool:
	if w.led:
		return true
	if w.had < _pic - 8 or w.had < 0:
		return true
	if w.hidden:
		return (_pic + w.no) % 8 == 0 or _turned and not _outside(w)
	return w.every == 1 or (_pic + w.no) % w.every == 0


func _outside(w: Walker) -> bool:
	for p in _view:
		if p.distance_to(w.where.origin) > _off_m:
			return true
	return false


var _off_m := 20.0
## It has just been told where it is: is it in sight, how far off, and how soon must it be asked again?
func placed(w: Walker) -> void:
	var since := _pic - w.had
	w.had = _pic
	if w.hidden or _turned or (_pic + w.no) % 8 == 0:
		w.hidden = _outside(w) and not w.led
	w.off2 = w.where.origin.distance_squared_to(_cam_was.origin)
	w.every = 1
	if w.off2 > 2500.0 and not w.led and w.left > _pace * 4.0:             # (close by, and just before it turns back: in every picture)
		var moves := _pace * 1.4
		if since > 0 and since <= 8:                             # (as far as it has just moved, if that was more)
			moves = maxf(moves, w.where.origin.distance_to(w.was_at) / since)
		w.every = Walker.rests(sqrt(w.off2), moves * w.bend(), _dots)
	w.was_at = w.where.origin


var _dots := 0.0012
var pickers: PickerView = null            # DEMO-TERRPICK


## A walker who only walks along, as it stands: with what it carries.
func _draw_walker(w: Walker, n: int, good: String, near_sq: float, cart_n: int) -> void:
	if Quality.too_far(w.off2) and not w.led:                              # GS1
		return
	if w.why == 1 and w.still and w.folk and pickers != null and w.off2 <= PickerView.near_sq() and pickers.put(w.where, good, w.beat):      # DEMO-TERRPICK: picking, near by
		return
	var a := w.on_
	if n > 0 and w.folk:                                      # E2: what it has with it, and its arms round it
		a += 2.0 * hands.carry(w.where, w.kind, w.f, w.on_, good, n, w.off2 > hands.near_sq)
	var look := Color(w.look, a)
	if w.off2 > near_sq:
		_put_in(w.far_i + w.f, w.where, look)
	else:
		_put_in(w.near_i + w.f, w.where, look)
		_put_in(w.shade_i + w.f, w.where, look)
	if cart_n >= 0:
		var full := CartLoads.level(cart_n, _room_cart, good)
		if not w.mix.is_empty():                               # O6: two or three goods at once
			loads.add_mix(sway(w.where, w.f, w.on_), w.mix, full)
		else:
			loads.add(sway(w.where, w.f, w.on_), good, full)


var _room_cart := 0


## The cart's box dips and rolls a little as the mule walks (as tools/kit/people/new/cart_frames.py has it); its load goes with it.
func sway(at: Transform3D, f: int, on_: float) -> Transform3D:
	var n: int = walkers["cart"].frames.size() - 1
	if f >= n:
		return at
	var w := TAU * (f + on_) / n
	var axle := Vector3(0, 0.5825, -0.95)
	var b := Basis(Vector3.RIGHT, (-0.012 + 0.007 * cos(2.0 * w + 0.6)) / -1.85) * Basis(Vector3.BACK, -deg_to_rad(0.45) * sin(w - 0.3))
	return at * Transform3D(b, axle - b * axle)


## Which moment of the walk: [the mesh, how far on towards the next one (0 to 1)].
func _moment(kind: String, still: bool, steps: float) -> Array:
	var n: int = walkers[kind].frames.size() - 1
	if still:
		return [n, 0.0]
	var on_ := fposmod(steps, 1.0) * n
	return [int(on_) % n, on_ - floorf(on_)]


func _drawn(what: String, mesh: Mesh, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true                                     # (white: without it the browser's renderer draws the carts and packs black)
	mm.mesh = mesh
	mm.instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.name = "Movers_" + what
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mi.visible = false
	add_child(mi)
	return mi


var walls_now := {}                    # W1: 8 m squares -> the outlines of what stands there, for the live carriers' ways too
var _building := false
const WAYS_US := 8000                  # N5c: how long in one picture its ways may be looked for
var _waits := 0                        # pictures in which it could not begin
## Work the day's trips out. In play one town a frame (v1.278), the old trips walking on meanwhile.
func _build() -> void:
	_building = true
	dirty = false
	var t0 := Time.get_ticks_usec()
	var spent := 0
	var fresh := []
	var hh: Households = field.households
	var town: Dictionary = field.households_town()
	for tid in Towns.ids():
		if PlotField.spread and not fresh.is_empty():
			spent += Time.get_ticks_usec() - t0
			await get_tree().process_frame
			t0 = Time.get_ticks_usec()
			town = field.households_town()
		if PlotField.spread:                                    # the ways to the trees, rocks and shores that nobody has found yet: a few in each picture (1.3 s in one go after a load)
			var since := [t0, 0]
			for q in field.ways_missing(field.gatherers.bind(tid)):
				await field.way_ahead(q[0], q[1], func() -> bool:
					field.hungry("the people")
					if Time.get_ticks_usec() - since[0] > int(field.purse(20.0) * 1000.0):   # SMOOTH1
						since[1] += Time.get_ticks_usec() - since[0]
						await get_tree().process_frame
						since[0] = Time.get_ticks_usec()
					return false)
			t0 = since[0]
			spent += since[1]
			spent += Time.get_ticks_usec() - t0
			await get_tree().process_frame
			t0 = Time.get_ticks_usec()
			town = field.households_town()
		var _fn := FreezeLog.now()
		field.walk_map(hh)                                    # R3: movers cross the paving too (F1: the one walking map)
		var b := Towns.book(tid)
		var work: Dictionary = field.trade_by.get(tid, {})
		var idx := []                                         # the town's own list of placed things -> field.services
		for i in field.services.size():
			if int(field.services[i].get("town", 0)) == tid:
				idx.append(i)
		var houses := []
		for h in field.plots.houses:
			if str(h.get("kind", "")) == "annex" or int(h.get("town", 0)) != tid:
				continue
			var fams: Array = field.fam_by_house.get(field.house_id(h), [])
			var water := fams.any(func(f): return (f.needs as Dictionary).has("water") and bool(f.needs.water.met))
			houses.append({"at": h.m, "water_at": b.at if water else null})
		var sellers := []
		var stalls: Array = work.get("stalls", [])
		for st in stalls:
			if str(st.get("seller", "")) == "" or int(st.service) >= idx.size():
				continue
			for h in field.plots.houses:
				if field.house_id(h) == str(st.seller):
					sellers.append({"home": h.m, "stall": field.services[idx[int(st.service)]].at})
					break
		_fn = FreezeLog.fine("walks: asked", _fn)
		var gs: Array = field.gatherers(tid)
		_fn = FreezeLog.fine("walks: gatherers", _fn)
		if PlotField.spread:                                    # (N5c: that much is one picture's work, the first time above all)
			spent += Time.get_ticks_usec() - t0
			await get_tree().process_frame
			t0 = Time.get_ticks_usec()
			field.walk_map(hh)
		var known := {}
		if PlotField.spread:                                    # N5c: the ways ahead, a few in each picture (all in one were 0.1 s after every flight of steps); then the same day as ever from them
			for look in 3:                                        # (a way that turns out not to be there makes it ask for another)
				var asked := []
				Movers.day(hh, houses, sellers, 7 + tid, gs, known, asked)
				for q in asked:
					field.hungry("the people")
					if Time.get_ticks_usec() - t0 > int(field.purse(WAYS_US / 1000.0) * 1000.0):
						spent += Time.get_ticks_usec() - t0
						await get_tree().process_frame
						t0 = Time.get_ticks_usec()
						field.walk_map(hh)
					known[q[3]] = Movers.day_way(hh, q[0], q[1], q[2])
				if asked.is_empty():
					break
			spent += Time.get_ticks_usec() - t0
			await get_tree().process_frame
			t0 = Time.get_ticks_usec()
			_fn = FreezeLog.now()
		fresh.append_array(Movers.day(hh, houses, sellers, 7 + tid, gs, known))
		_fn = FreezeLog.fine("walks: trips", _fn)
	var rng := RandomNumberGenerator.new()
	var room_of := {}
	var walls := {}                                           # 8 m squares -> the outlines of the houses there
	for h in field.plots.houses:
		var poly := PackedVector2Array(h.poly)
		var box := Rect2(poly[0], Vector2.ZERO)
		for q in poly:
			box = box.expand(q)
		box = box.grow(1.6)
		for x in range(int(floor(box.position.x / 8.0)), int(floor(box.end.x / 8.0)) + 1):
			for z in range(int(floor(box.position.y / 8.0)), int(floor(box.end.y / 8.0)) + 1):
				var c := Vector2i(x, z)
				if not walls.has(c):
					walls[c] = []
				walls[c].append(poly)
	for G: OpenGround in hh._grounds:                         # W1: and of what stands on open ground
		for poly in G.raws:
			var box := Rect2(poly[0], Vector2.ZERO)
			for q in poly:
				box = box.expand(q)
			box = box.grow(1.6)
			for x in range(int(floor(box.position.x / 8.0)), int(floor(box.end.x / 8.0)) + 1):
				for z in range(int(floor(box.position.y / 8.0)), int(floor(box.end.y / 8.0)) + 1):
					var c := Vector2i(x, z)
					if not walls.has(c):
						walls[c] = []
					walls[c].append(poly)
	for poly: PackedVector2Array in field.door_steps.outlines():   # X2: nor of the steps at the doors; who lives there walks up the middle of them
		var box := Rect2(poly[0], Vector2.ZERO)
		for q in poly:
			box = box.expand(q)
		box = box.grow(0.8)
		for x in range(int(floor(box.position.x / 8.0)), int(floor(box.end.x / 8.0)) + 1):
			for z in range(int(floor(box.position.y / 8.0)), int(floor(box.end.y / 8.0)) + 1):
				var c := Vector2i(x, z)
				if not walls.has(c):
					walls[c] = []
				walls[c].append(poly)
	for r in field.ramps().on_ground():                       # R2: nor of a ramp down to open ground; who is on it keeps between its kerbs
		var poly := Ramps.shape(r)
		var box := Rect2(poly[0], Vector2.ZERO)
		for q in poly:
			box = box.expand(q)
		box = box.grow(1.6)
		for x in range(int(floor(box.position.x / 8.0)), int(floor(box.end.x / 8.0)) + 1):
			for z in range(int(floor(box.position.y / 8.0)), int(floor(box.end.y / 8.0)) + 1):
				walls.get_or_add(Vector2i(x, z), []).append(poly)
	walls_now = walls
	var fishers := {}                                         # H1: where the houses stand whose man goes out in a new gozzo
	if FishingDay.on() and bool(FishTrips.cfg().others):
		for h in field.plots.houses:
			if int((field.trade_by.get(int(h.get("town", 0)), {}).get("boats", {}) as Dictionary).get(field.house_id(h), 0)) > 0:
				fishers[h.m] = true
	var ys_of := {}                                           # one height list per way (trips share ways)
	var twins := {}                                           # PAIR1
	var bent := {}                                            # X2: the ways that pass a door with steps, led round them, or begin or end at one, made to go up them
	for t in fresh:
		var home: Vector2 = t.path[0]
		if not field.door_steps.list.is_empty():
			var bkey := "%d %s" % [hash(t.path), t.kind]
			if not bent.has(bkey):                                # first round the steps at the doors on the way, then up those at his own
				bent[bkey] = field.door_steps.walked(t.path, t.cum, {"people": 0.3, "mule": 0.5, "cart": 0.75}[t.kind], t.kind == "people")
				if PlotField.spread and Time.get_ticks_usec() - t0 > 6000:
					spent += Time.get_ticks_usec() - t0
					await get_tree().process_frame
					t0 = Time.get_ticks_usec()
			if not (bent[bkey] as Dictionary).is_empty():
				t.path = bent[bkey].path
				t.cum = bent[bkey].cum
		if not field._stands_at.is_empty():                       # N26: in by the steps or the level way of a building's terrace
			var skey := "stand %d" % hash(t.path)
			if not bent.has(skey):
				bent[skey] = Stands.walked(t.path, field._stands_at)
			if not (bent[skey] as Dictionary).is_empty():
				t.path = bent[skey].path
				t.cum = bent[skey].cum
		var key: int = hash(t.path)
		if not ys_of.has(key):
			ys_of[key] = field.walk_heights(t.path, t.cum)        # a curb or a step is taken over a stride, not in a jump
			ys_of[key].merge(Movers.efforts(t.cum, ys_of[key].ys))
		t.merge(ys_of[key])                                       # "ys" and "treads" (G1)
		Movers.climbs(t)                                          # DEMO-EFFORT3: now that the climb is known: slow up the steps, each way its own time
		var rkey := "%d %s" % [key, t.kind]
		if not room_of.has(rkey):
			room_of[rkey] = _room(t.path, {"people": 0.32, "mule": 0.55, "cart": 0.8}[t.kind], walls)
			if PlotField.spread and Time.get_ticks_usec() - t0 > 6000:
				spent += Time.get_ticks_usec() - t0
				await get_tree().process_frame
				t0 = Time.get_ticks_usec()
		t["room"] = room_of.get(rkey, [])
		var me := [home, snappedf(float(t.start), 0.1)]
		var nth := 0
		if t.kind == "people":                                   # PAIR1: the sellers of two families of one house stand at one stall all day: side by side; and so do two of one house who set out in one moment
			var spot := me if t.has("why") else [home, t.path[-1]]
			nth = int(twins.get(spot, 0))
			twins[spot] = nth + 1
			if twins.has(["me"] + me):
				me.append(nth)
			twins[["me"] + me] = true
		rng.seed = hash(me)                                        # v1.278: who it is, the same every day
		t["look"] = Color(rng.randf(), rng.randf(), rng.randf(), 0.0)
		t["who"] = "woman" if rng.randf() < (0.65 if str(t.get("why", "")) == "water" else 0.35) else "man"
		if fishers.has(home):                                # H1: from a fishing house: the man may be at sea in its boat
			t["who"] = "woman"
		t["tall"] = rng.randf_range(0.94, 1.04) * (0.95 if t.who == "woman" else 1.0)
		t["aside"] = rng.randf_range(0.2, 0.75) if t.kind != "cart" else 0.0
		if nth > 0:
			t["aside"] = float(t.aside) - float(Movers.cfg.beside_m) * nth
		t["step"] = rng.randf()
	trips = fresh
	spent += Time.get_ticks_usec() - t0
	build_ms = spent / 1000
	_building = false


## v1.278: how far from the middle of the way somebody `half` wide can keep at each point without brushing a house:
## [on one side, on the other]. Below 0: the way itself is too near a wall, and they walk that far out from it.
const StairRound := preload("res://scripts/stair_round.gd")
func _room(path: PackedVector2Array, half: float, walls: Dictionary) -> Array:
	var out := [PackedFloat32Array(), PackedFloat32Array()]
	for i in path.size():
		var p := path[i]
		var d := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var n := Vector2(-d.y, d.x)
		var near: Array = walls.get(Vector2i(int(floor(p.x / 8.0)), int(floor(p.y / 8.0))), [])
		var on_steps := is_finite(field.door_steps.height(p))      # X2: up the middle of his own steps
		for side in 2:
			var nn := n if side == 0 else -n
			var got := 0.0
			for a: float in [] if on_steps else [0.75, 0.5, 0.25, 0.0, -0.25, -0.5, -0.8]:
				var q := p + nn * a
				var free := true
				for poly: PackedVector2Array in near:
					if Geometry2D.is_point_in_polygon(q, poly):
						free = false
						break
					for k in poly.size():
						if Geometry2D.get_closest_point_to_segment(q, poly[k], poly[(k + 1) % poly.size()]).distance_squared_to(q) < half * half:
							free = false
							break
					if not free:
						break
				if free:
					got = a
					break
			out[side].append(got)
	for side in 2:                                            # no sideways jumps
		var o: PackedFloat32Array = out[side]
		for i in range(1, o.size()):
			o[i] = minf(o[i], o[i - 1] + 0.2)
		for i in range(o.size() - 2, -1, -1):
			o[i] = minf(o[i], o[i + 1] + 0.2)
		out[side] = o
	for R in field._walk_rounds:                               # ST3: on a spiral neither into the post nor over the edge
		for i in path.size():
			if (R[0] as Rect2).has_point(path[i]):
				var most := StairRound.aside(R[1], path[i])
				for side in 2:
					out[side][i] = out[side][i] if is_nan(most) else minf(out[side][i], most)
	field.feet().narrow(path, out)                             # P1: and on the planks
	return out


## RC3: the carriers the live rules move (LiveView hands them over each frame): drawn as the same walking figures, whether
## or not the other people are switched on. [{"kind": people / child / mule / cart, "w": as Movers.where gives, "aside",
## "look", "tall", "who", "step"}]
var guests: Array = []
var more := Callable()                 # FEAST1: (this, how near is near, squared) -> how many: who draws people of their own with these meshes, on one evening a year
var _some := false                     # somebody was drawn in the last frame


func _process(_delta: float) -> void:
	var _fz := Time.get_ticks_usec()                         # O4: a named part of the freeze log
	_walk_all(_delta)
	FreezeLog.part("people and carts", _fz)


func _walk_all(_delta: float) -> void:
	var folk := guests + HoistShow.crews + WorksYard.crews                     # T3-hoist: and the men of a leudo who go ashore and come back
	HoistShow.crews.clear()
	WorksYard.crews.clear()                                   # HARB1: the masons at the harbour
	visible = (on or not folk.is_empty() or not guests_quick.is_empty() or more.is_valid())
	if (not visible and not _some) or field == null:           # (E2: when the last one has gone, the lanes and the hands are emptied once more)
		return
	if on and dirty and not _building and (not PlotField.spread or (field.live_view == null or field.live_view._late < 8000) and field._steps.is_empty() and field._plans_left.is_empty() and field.live_planned != Engine.get_process_frames() and not field.crowded(_waits)):   # v1.278: once the town itself has been drawn (V3: and not in the very picture in which the live fish got its new plan)
		var _fn := FreezeLog.now()
		_waits = 0
		_build()
		FreezeLog.fine("who walks where today (first town)", _fn)
	elif on and dirty and not _building:
		_waits += 1
	if trips.is_empty() and folk.is_empty() and guests_quick.is_empty() and not _some and not more.is_valid():   # E2: when nobody is left (a new game) the last ones are taken away first
		return
	var t0 := Time.get_ticks_usec()
	var now := Coin.clock                                    # v1.277: seconds, so that nobody runs when the night goes by quickly
	_room_for_all()
	look_out()
	_out = {"people": 0, "mule": 0, "cart": 0}
	if pickers != null:
		pickers.begin()
	for q in _dim:                                             # Y8: (those of the last frame are whole again unless told otherwise)
		(q[0] as MultiMesh).set_instance_color(q[1], Color.WHITE)
	_dim.clear()
	loads.clear()
	carts.clear()
	hands.clear()
	var room_c := int(Movers.cfg.per_trip.cart)
	_room_cart = room_c
	var eye := _cam_was.origin
	var near_sq := pow(float(Movers.cfg.get("near_m", 30.0)), 2.0)   # farther than this a person is drawn with few triangles
	if on and (not is_same(_trips_of, trips) or _on_trips.size() != trips.size()):
		_walkers_of_trips()
	if on:
		for w in _on_trips:
			if now < w.start or now > w.end:                       # not out now
				continue
			_out[w.sort] += 1
			if due(w):
				w.at_time(now)
				placed(w)
			if w.hidden:
				continue
			var n := w.holds(now) if w.folk else 0
			_draw_walker(w, n, w.good if w.why != 2 else ("water_empty" if w.out_yet(now) else "water"), near_sq, w.n if w.kind == "cart" and w.out_yet(now) else -1)   # (a cart: full on the way out, unloaded half way through its stop)
	for w in guests_quick:                                    # the live carriers
		_draw_walker(w, w.n, w.good, near_sq, w.n if w.kind == "cart" else -1)
	if more.is_valid():                                       # FEAST1
		_out["people"] = int(_out["people"]) + int(more.call(self, near_sq))
	for g in folk:                                         # RC3: the live carriers
		var w: Dictionary = g.w
		var kind: String = g.kind
		var d: Vector2 = w.dir
		var out_by := float(g.aside)
		var seen := float(g.get("seen", 1.0))                 # Y8
		if w.has("room"):                                     # W1: off the stalls and walls, as everybody else
			var room: PackedFloat32Array = w.room[1 if bool(w.back) else 0]
			out_by = minf(out_by, lerpf(room[int(w.i) - 1], room[int(w.i)], float(w.u)))
			if out_by < 0.0:                                    # (PAIR1)
				room = w.room[0 if bool(w.back) else 1]
				out_by = maxf(out_by, -lerpf(room[int(w.i) - 1], room[int(w.i)], float(w.u)))
		if g.has("past"):                                      # FEAST2: round the people of the evening
			out_by += Walker.past_at(g.past, float(w.walked))
		var at: Vector2 = (w.at as Vector2) + Vector2(-d.y, d.x) * out_by
		var f := 0
		var look: Color = g.look
		var basis := Basis(Vector3.UP, atan2(d.x, d.y))
		if kind in ["people", "child"]:
			kind = str(g.who)
			basis = basis.scaled(Vector3.ONE * float(g.tall))
		else:
			basis = basis * Basis(Vector3.RIGHT, -atan(clampf(float(w.slope), -0.5, 0.5)))
		var mo := _moment(kind, bool(w.still), float(w.walked) / (float(walkers[kind].stride) * float(g.tall)) + float(g.step))
		f = mo[0]
		look = Color(g.look, mo[1])
		var spot := Vector3(at.x, float(w.y), at.y)
		var off := spot.distance_squared_to(eye)
		if Quality.too_far(off):                              # GS1
			continue
		var far := off > near_sq
		if g.has("by"):                                       # P2: the two who pulled their boat up: from there into their walk, and the child all the way as the child it was
			var by: BeachHaulShow = g.by
			var boy := str(g.kind) == "child"
			if boy and spot.distance_squared_to(eye) < pow(float(BeachHaul.cfg.times.own_child), 2.0) or not boy and float(g.goes) < 1.0:
				var name_ := "boy" if boy else "man"
				var steps := float(w.walked) / (float(BeachHaulShow.parts[name_].stride)) + float(g.step)
				var n := int(g.get("n", 0))
				var fists := by.walk(name_, Transform3D(Basis(Vector3.UP, atan2(d.x, d.y)), spot), steps, bool(w.still), n > 0, float(g.goes), g.look)
				if n > 0:
					hands.carry(Transform3D(basis, spot), kind, f, look.a, str(g.good), n, false, fists, float(g.goes))
				_by[[by, name_]] = Engine.get_process_frames()
				_out["people"] = int(_out["people"]) + 1
				continue
		if g.has("cart"):                                     # HC2: both hands on his sack truck, laden or empty
			var hold: int = hands.pushes()
			if hold > 0:
				look.a += 2.0 * hold
				carts.push(Transform3D(Basis(Vector3.UP, atan2(d.x, d.y)), spot), float(w.slope), float(w.get("ahead", float(w.slope) * float(CartLoads.cfg.truck.ahead_m))), hands.spot(kind, f, mo[1], "push").origin * float(g.tall), float(w.walked), g.get("mix", [str(g.get("good", ""))]), int(g.get("n", 0)))
		elif str(g.kind) in ["people", "child"] and int(g.get("n", 0)) > 0:
			look.a += 2.0 * hands.carry(Transform3D(basis, spot), kind, f, look.a, str(g.good), int(g.n), spot.distance_squared_to(eye) > hands.near_sq, Vector3.ZERO, 1.0, seen)
		_put(kind, f, Transform3D(basis, spot), look, far, seen)
		if kind == "cart":
			var full := CartLoads.level(int(g.get("n", 0)), room_c, str(g.get("good", "")))
			if g.has("mix"):                                     # O6: two or three goods at once
				loads.add_mix(sway(Transform3D(basis, spot), f, look.a), g.mix, full)
			else:
				loads.add(sway(Transform3D(basis, spot), f, look.a), str(g.get("good", "")), full)
	for q in _by.keys():
		if _by[q] != Engine.get_process_frames():
			(q[0] as BeachHaulShow).walked(q[1])
			_by.erase(q)
	loads.done()
	carts.done()
	hands.done()
	if pickers != null:
		pickers.done()
	_some = _all_put() or not _by.is_empty()
	for q in _dim:                                             # Y8
		(q[0] as MultiMesh).set_instance_color(q[1], Color(1.0, 1.0, 1.0, q[2]))
	frame_us = Time.get_ticks_usec() - t0


## For pictures (--peopleshots=<dir>, with --play --freshstart --freshdays=6): the busiest spot on the lanes at three times of
## the day, from 6, 20 and 60 m.
func _people_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	while field == null:
		await get_tree().process_frame
	for i in 60:
		await get_tree().process_frame
	on = true
	dirty = true
	for i in 200:
		await get_tree().process_frame
		if not dirty and not _building:
			break
	print("People: %d trips" % trips.size())
	var cam := get_viewport().get_camera_3d()
	var day_s := float(Coin.cfg.rent.every_seconds)
	for ph in [0.12, 0.3, 0.5]:
		Coin.clock = ph * day_s
		var out: Array = []
		for t in trips:
			if t.kind == "people" and Coin.clock >= float(t.start) and Coin.clock <= float(t.end):
				var w := Movers.where(t, Coin.clock)
				if bool(w.seen):
					out.append(w)
		var best: Dictionary = {}
		var most := -1
		for w in out:
			var k := out.filter(func(q): return (q.at as Vector2).distance_to(w.at) < 5.0).size()
			if k > most:
				most = k
				best = w
		print("People: at %.2f of the day %d out, %d together" % [ph, out.size(), most])
		if best.is_empty():
			continue
		for d in [6.0, 20.0, 60.0]:
			Coin.clock = ph * day_s
			cam.set_view({"name": "p", "target": Vector3(best.at.x, float(best.y) + 0.8, best.at.y), "yaw": rad_to_deg(atan2(best.dir.x, best.dir.y)) + 25.0, "pitch": -24.0 if d < 10.0 else -38.0, "dist": d, "fov": 45.0})
			for i in 8:
				await get_tree().process_frame
				Coin.clock = ph * day_s
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/new-%02d-%02dm.png" % [dir, int(ph * 100), int(d)])
	get_tree().quit()


var _out := {"people": 0, "mule": 0, "cart": 0}
## How many movers are out now, by kind.
func counts() -> Dictionary:
	return _out
