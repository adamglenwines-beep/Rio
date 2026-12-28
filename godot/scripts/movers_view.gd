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
	loads = CartLoads.new()
	loads.name = "CartLoads"
	add_child(loads)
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
	for kind in walkers:
		_mm[kind] = []
		for f in walkers[kind].frames.size():
			var mat: Material = looks[kind]
			_mm[kind].append(_drawn("%s_%d" % [kind, f], walkers[kind].frames[f], hands.dressed(mat, kind, f)))
			var mi: MultiMeshInstance3D = _mm[kind][-1]
			if walkers[kind].has("far"):                       # P1: in full only for the eye; its shadow comes from the light one
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif str(kind).ends_with("_shade"):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


## One more person, mule or cart to draw. A person far off is the light figure; one nearby is the full one, with the light
## one's shadow.
## seen: how much of it is there (Y8: somebody who fades in or out).
func _put(put: Dictionary, kind: String, f: int, where: Transform3D, look: Color, far: bool, seen := 1.0) -> void:
	var kinds := [kind]
	if walkers.has(kind) and walkers[kind].has("far"):
		kinds = [kind + "_far"] if far else [kind, kind + "_shade"]
	for k in kinds:
		var key := [k, f]
		if not put.has(key):
			put[key] = []
		if seen < 1.0:
			_dim.append([_mm[k][f], put[key].size() / 2, seen])
		put[key].append(where)
		put[key].append(look)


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
					if Time.get_ticks_usec() - since[0] > 20000:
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
		var deliveries := []
		for so in work.get("stores", []):
			if int(so.service) >= idx.size():
				continue
			for gk in so.get("gave", {}):
				var k := int(str(gk).get_slice("/", 1))
				if RealCarry.on and LiveFish.on() and NewTime.foods().has(str(gk).get_slice("/", 0)):
					continue                                  # RC3: fish is carried by the live carriers (guests below), not acted out a second time
				if k < stalls.size() and int(stalls[k].service) < idx.size() and int(so.gave[gk]) > 0:
					deliveries.append({"from": field.services[idx[int(so.service)]].at, "to": field.services[idx[int(stalls[k].service)]].at, "units": int(so.gave[gk]), "good": str(gk).get_slice("/", 0)})
		for dv0 in deliveries:
			dv0["why"] = "store"
		deliveries.append_array(extra_hauls(tid, idx))          # v1.165: building sites, boats, a new town's site
		var tally: Dictionary = work.get("carry", {})
		_fn = FreezeLog.fine("walks: asked", _fn)
		var gs: Array = field.gatherers(tid)
		_fn = FreezeLog.fine("walks: gatherers", _fn)
		if PlotField.spread:                                    # (N5c: that much is one picture's work, the first time above all)
			spent += Time.get_ticks_usec() - t0
			await get_tree().process_frame
			t0 = Time.get_ticks_usec()
			field.walk_map(hh)
		var by := {"mules": int(tally.get("mules", 0)), "carts": int(tally.get("carts", 0))}
		var known := {}
		if PlotField.spread:                                    # N5c: the ways ahead, a few in each picture (all in one were 0.1 s after every flight of steps); then the same day as ever from them
			for look in 3:                                        # (a way that turns out not to be there makes it ask for another)
				var asked := []
				Movers.day(hh, houses, sellers, deliveries, by, 7 + tid, gs, known, asked)
				for q in asked:
					if Time.get_ticks_usec() - t0 > WAYS_US:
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
		fresh.append_array(Movers.day(hh, houses, sellers, deliveries, by, 7 + tid, gs, known))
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
		t.merge(ys_of[key])                                       # "ys" and "treads" (G1)
		var rkey := "%d %s" % [key, t.kind]
		if not room_of.has(rkey):
			room_of[rkey] = _room(t.path, {"people": 0.32, "mule": 0.55, "cart": 0.8}[t.kind], walls)
			if PlotField.spread and Time.get_ticks_usec() - t0 > 6000:
				spent += Time.get_ticks_usec() - t0
				await get_tree().process_frame
				t0 = Time.get_ticks_usec()
		t["room"] = room_of.get(rkey, [])
		rng.seed = hash([home, snappedf(float(t.start), 0.1)])     # v1.278: who it is, the same every day
		t["look"] = Color(rng.randf(), rng.randf(), rng.randf(), 0.0)
		t["who"] = "woman" if rng.randf() < (0.65 if str(t.get("why", "")) == "water" else 0.35) else "man"
		if fishers.has(home):                                # H1: from a fishing house: the man may be at sea in its boat
			t["who"] = "woman"
		t["tall"] = rng.randf_range(0.94, 1.04) * (0.95 if t.who == "woman" else 1.0)
		t["aside"] = rng.randf_range(0.2, 0.75) if t.kind != "cart" else 0.0
		t["step"] = rng.randf()
	trips = fresh
	spent += Time.get_ticks_usec() - t0
	build_ms = spent / 1000
	_building = false


## v1.278: how far from the middle of the way somebody `half` wide can keep at each point without brushing a house:
## [on one side, on the other]. Below 0: the way itself is too near a wall, and they walk that far out from it.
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
	field.feet().narrow(path, out)                             # P1: and on the planks
	return out


## v1.165: the town's other carrying as deliveries {from, to, units, why}: materials from the town's
## store (its first store house, else the well's heap) to each house going up; what its boats landed
## today from the dock (or the trading post) to the store, and what they loaded the other way; and stone
## and coin carried overland to a new town's site. Numbers: movers.json "hauls".
func extra_hauls(tid: int, idx: Array) -> Array:
	var H: Dictionary = Movers.cfg.get("hauls", {})
	var out := []
	var b := Towns.book(tid)
	var store: Vector2 = b.at
	var dock = null
	var post = null
	for i in idx:
		var sv: Dictionary = field.services[i]
		if sv.has("site"):
			continue
		if Trades.cfg.get("stores", {}).has(str(sv.kind)) and store == b.at:
			store = sv.at
		if str(sv.kind) == "dock" and dock == null:
			dock = sv.at
		if str(sv.kind) == "trade_post" and post == null:
			post = sv.at
	if bool(H.get("sites", true)):
		for st in field.sites:
			if int(field.house_town.get(st.id, 0)) != tid:
				continue
			for h in field.plots.houses:
				if field.house_id(h) == str(st.id):
					out.append({"from": store, "to": h.m, "units": int(H.get("site_units", 6)), "why": "site", "looks": "stone" if hash(str(st.id)) % 2 == 0 else "wood"})   # (looks: the rules do not say what it is, so no number is shown on the map)
					break
	if bool(H.get("boats", true)) and (dock != null or post != null):
		var landed := {"dock": 0, "post": 0}
		var loaded := {"dock": 0, "post": 0}
		for g in Records.keys([tid]):
			if str(g) == "coin":
				continue
			var by: Dictionary = Records.latest_by([tid], str(g))
			landed.dock += int(by.get("route_in", 0)) + int(by.get("founding_in", 0))
			landed.post += int(by.get("ship_in", 0))
			loaded.dock += absi(int(by.get("route_out", 0))) + absi(int(by.get("founding_out", 0)))
			loaded.post += absi(int(by.get("ship_out", 0)))
		for w in ["dock", "post"]:
			var at = dock if w == "dock" else post
			if at == null:
				at = dock if dock != null else post
			if RealCarry.on and w == "dock":                    # N34: what a route's boat brings today, from the moment it is there (the records say it only tomorrow)
				for r in Routes.list:
					if int(r.to) == tid and not Routes.is_land(r) and bool(r.get("sails", true)) and Routes.stored(str(r.good)) and int(r.last) > 0 and r.has("go"):
						out.append({"from": at, "to": store, "units": int(r.last), "why": "boat", "good": str(r.good), "after": Coin.hour(minf(float(r.go.ashore) + float(r.go.late), 1.0))})
			if RealCarry.on:                                     # RC5: good by good, so each run knows what it carries and can show its number
				for g in Records.keys([tid]):
					if str(g) == "coin":
						continue
					var by: Dictionary = Records.latest_by([tid], str(g))
					var up := int(by.get("founding_in", 0)) if w == "dock" else int(by.get("ship_in", 0))
					var down := absi(int(by.get("route_out", 0))) + absi(int(by.get("founding_out", 0))) if w == "dock" else absi(int(by.get("ship_out", 0)))
					if up > 0 and not (w == "dock" and LiveFish.on() and NewTime.foods().has(str(g))):   # (K3: a live food off a boat is carried by the live carriers)
						out.append({"from": at, "to": store, "units": up, "why": "boat", "good": str(g)})
					if down > 0:
						out.append({"from": store, "to": at, "units": down, "why": "boat", "good": str(g)})
				continue
			if int(landed[w]) > 0:
				out.append({"from": at, "to": store, "units": int(landed[w]), "why": "boat"})
			if int(loaded[w]) > 0:
				out.append({"from": store, "to": at, "units": int(loaded[w]), "why": "boat"})
	for sv in field.site_list(tid):                            # W1: what came yesterday to a quay, pier or breakwall still being built (N17: or a terrace)
		if bool(H.get("sites", true)):
			for g in sv.site.get("came", {}):
				out.append({"from": store, "to": field.site_foot(sv), "units": int(sv.site.came[g]), "why": "site", "good": str(g)})
	if bool(H.get("founding", true)):
		for sv in field.services:
			if Founding.is_site(sv) and int(sv.site.get("from", -1)) == tid and not bool(sv.site.get("boat", false)):
				out.append({"from": b.at, "to": sv.at, "units": int(H.get("founding_units", 6)), "why": "founding", "looks": "stone"})
	return out


## RC3: the carriers the live rules move (LiveView hands them over each frame): drawn as the same walking figures, whether
## or not the other people are switched on. [{"kind": people / child / mule / cart, "w": as Movers.where gives, "aside",
## "look", "tall", "who", "step"}]
var guests: Array = []
var _some := false                     # somebody was drawn in the last frame


func _process(_delta: float) -> void:
	var _fz := Time.get_ticks_usec()                         # O4: a named part of the freeze log
	_walk_all(_delta)
	FreezeLog.part("people and carts", _fz)


func _walk_all(_delta: float) -> void:
	var folk := guests + HoistShow.crews                     # T3-hoist: and the men of a leudo who go ashore and come back
	HoistShow.crews.clear()
	visible = (on or not folk.is_empty())
	if (not visible and not _some) or field == null:           # (E2: when the last one has gone, the lanes and the hands are emptied once more)
		return
	if on and dirty and not _building and (not PlotField.spread or (field.live_view == null or field.live_view._late < 8000) and field._steps.is_empty() and field._plans_left.is_empty() and field.live_planned != Engine.get_process_frames() and not field.crowded(_waits)):   # v1.278: once the town itself has been drawn (V3: and not in the very picture in which the live fish got its new plan)
		var _fn := FreezeLog.now()
		_waits = 0
		_build()
		FreezeLog.fine("who walks where today (first town)", _fn)
	elif on and dirty and not _building:
		_waits += 1
	if trips.is_empty() and folk.is_empty() and not _some:   # E2: when nobody is left (a new game) the last ones are taken away first
		return
	var t0 := Time.get_ticks_usec()
	var now := Coin.clock                                    # v1.277: seconds, so that nobody runs when the night goes by quickly
	var put := {}                                            # [kind, moment of the walk] -> [place, colours, ...]
	_out = {"people": 0, "mule": 0, "cart": 0}
	for q in _dim:                                             # Y8: (those of the last frame are whole again unless told otherwise)
		(q[0] as MultiMeshInstance3D).multimesh.set_instance_color(q[1], Color.WHITE)
	_dim.clear()
	loads.clear()
	hands.clear()
	var room_c := int(Movers.cfg.per_trip.cart)
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if cam != null else Vector3.ZERO
	var near_sq := pow(float(Movers.cfg.get("near_m", 30.0)), 2.0)   # farther than this a person is drawn with few triangles
	for t in (trips if on else []):
		if now < float(t.start) or now > float(t.end):            # not out now: skipped without a call
			continue
		var w := Movers.where(t, now)
		if not bool(w.seen):
			continue
		var kind: String = t.kind
		_out[kind] = int(_out[kind]) + 1
		var d: Vector2 = w.dir
		var at: Vector2 = w.at
		var f := 0
		var look: Color = t.look
		var basis := Basis(Vector3.UP, atan2(d.x, d.y))
		var room: PackedFloat32Array = t.room[1 if bool(w.back) else 0]
		at += Vector2(-d.y, d.x) * minf(float(t.aside), lerpf(room[int(w.i) - 1], room[int(w.i)], float(w.u)))   # each keeps to their own side of the lane, off the walls
		if kind != "people":
			basis = basis * Basis(Vector3.RIGHT, -atan(clampf(float(w.slope), -0.5, 0.5)))
		else:
			kind = t.who
			basis = basis.scaled(Vector3.ONE * float(t.tall))
		var mo := _moment(kind, bool(w.still), float(w.walked) / float(walkers[kind].stride) + float(t.step))
		f = mo[0]
		look = Color(t.look, mo[1])
		var spot := Vector3(at.x, float(w.y), at.y)
		var off := spot.distance_squared_to(eye)
		if Quality.too_far(off):                              # GS1
			continue
		var far := off > near_sq
		if t.kind == "people":                 # E2: what it has with it, and its arms round it
			var has := Movers.carries(t, w, now)
			if not has.is_empty():
				look.a += 2.0 * hands.carry(Transform3D(basis, spot), kind, f, look.a, str(has[0]), int(has[1]), spot.distance_squared_to(eye) > hands.near_sq)
		_put(put, kind, f, Transform3D(basis, spot), look, far)
		if kind == "cart" and not bool(w.back) and (not bool(w.still) or now < float(t.end) - float(t.len) / maxf(0.1, float(t.speed)) - float(t.stay) * 0.5):   # full on the way out, unloaded half way through its stop
			loads.add(sway(Transform3D(basis, spot), f, look.a), str(t.get("good", t.get("looks", ""))), CartLoads.level(int(t.get("n", 0)), room_c, str(t.get("good", ""))))
	for g in folk:                                         # RC3: the live carriers
		var w: Dictionary = g.w
		var kind: String = g.kind
		var d: Vector2 = w.dir
		var out_by := float(g.aside)
		var seen := float(g.get("seen", 1.0))                 # Y8
		if w.has("room"):                                     # W1: off the stalls and walls, as everybody else
			var room: PackedFloat32Array = w.room[1 if bool(w.back) else 0]
			out_by = minf(out_by, lerpf(room[int(w.i) - 1], room[int(w.i)], float(w.u)))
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
		if str(g.kind) in ["people", "child"] and int(g.get("n", 0)) > 0:
			look.a += 2.0 * hands.carry(Transform3D(basis, spot), kind, f, look.a, str(g.good), int(g.n), spot.distance_squared_to(eye) > hands.near_sq, Vector3.ZERO, 1.0, seen)
		_put(put, kind, f, Transform3D(basis, spot), look, far, seen)
		if kind == "cart":
			loads.add(sway(Transform3D(basis, spot), f, look.a), str(g.get("good", "")), CartLoads.level(int(g.get("n", 0)), room_c, str(g.get("good", ""))))
	for q in _by.keys():
		if _by[q] != Engine.get_process_frames():
			(q[0] as BeachHaulShow).walked(q[1])
			_by.erase(q)
	loads.done()
	hands.done()
	_some = not put.is_empty() or not _by.is_empty()
	for kind in _mm:
		for f in _mm[kind].size():
			var mi: MultiMeshInstance3D = _mm[kind][f]
			var L: Array = put.get([kind, f], [])
			mi.visible = not L.is_empty()
			if L.is_empty():
				continue
			var mm := mi.multimesh
			if mm.instance_count < L.size() / 2:
				mm.instance_count = L.size() / 2 + 8
				for i in mm.instance_count:
					mm.set_instance_color(i, Color.WHITE)
			for i in L.size() / 2:
				mm.set_instance_transform(i, L[i * 2])
				mm.set_instance_custom_data(i, L[i * 2 + 1])
			mm.visible_instance_count = L.size() / 2
	for q in _dim:                                             # Y8
		(q[0] as MultiMeshInstance3D).multimesh.set_instance_color(q[1], Color(1.0, 1.0, 1.0, q[2]))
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
