class_name MoversView
extends Node3D
## Follow-on D (v1.154): draws the movers (Movers has the rules). Since v1.278 people, mules and
## carts (made by tools/bake_walkers.gd), one MultiMesh for each moment of the walk; before, plain blocks. The day's trips are worked out again when the
## town changes (`dirty`) and the blocks moved every frame from the hour of the day.

static var on := false                 # Menu: Movers (off by default until Adam has seen it); flag --movers

var field: PlotField
var dirty := true
var trips: Array = []
var _mm := {}                          # kind -> MultiMeshInstance3D
var build_ms := 0
var frame_us := 0                      # the last frame's update, in microseconds (for the report)


var walkers := {}                      # v1.278: kit/people/walkers.res: kind -> {"frames": the walk in 12 moments, then standing, "stride"}
static var figures := true             # v1.278: off (flag --moverblocks) = the plain blocks


func _ready() -> void:
	Movers.ready()
	if OS.get_cmdline_user_args().has("--moverblocks"):
		figures = false
	var C: Dictionary = Movers.cfg
	if figures and ResourceLoader.exists("res://kit/people/walkers.res"):
		walkers = (load("res://kit/people/walkers.res") as Resource).get_meta("walkers")
	var look := ShaderMaterial.new()
	look.shader = load("res://shaders/walkers.gdshader")
	if walkers.is_empty():
		for kind in ["people", "mule", "cart"]:
			var box := BoxMesh.new()
			box.size = Vector3(float(C[kind].size[0]), float(C[kind].size[1]), float(C[kind].size[2]))
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(C[kind].colour[0], C[kind].colour[1], C[kind].colour[2])
			mat.roughness = 0.9
			_mm[kind] = [_drawn(kind, box, mat)]
		return
	for kind in walkers:
		_mm[kind] = []
		for f in walkers[kind].frames.size():
			_mm[kind].append(_drawn("%s_%d" % [kind, f], walkers[kind].frames[f], look))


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
		hh.set_lanes(town.lanes, Households.piazzas_of(town.services))   # R3: movers cross the paving too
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
		fresh.append_array(Movers.day(hh, houses, sellers, deliveries, {"mules": int(tally.get("mules", 0)), "carts": int(tally.get("carts", 0))}, 7 + tid, field.gatherers(tid)))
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
	walls_now = walls
	var ys_of := {}                                           # one height list per way (trips share ways)
	for t in fresh:
		var key: int = hash(t.path)
		if not ys_of.has(key):
			var ys := PackedFloat32Array()
			for q in (t.path as PackedVector2Array):
				ys.append(field.walk_y(q))
			var even := ys.duplicate()                           # a curb or a step is taken over a stride, not in a jump
			for i in range(1, ys.size() - 1):
				even[i] = (ys[i - 1] + 2.0 * ys[i] + ys[i + 1]) * 0.25
			ys_of[key] = even
		t["ys"] = ys_of[key]
		var rkey := "%d %s" % [key, t.kind]
		if not walkers.is_empty() and not room_of.has(rkey):
			room_of[rkey] = _room(t.path, {"people": 0.32, "mule": 0.55, "cart": 0.8}[t.kind], walls)
			if PlotField.spread and Time.get_ticks_usec() - t0 > 6000:
				spent += Time.get_ticks_usec() - t0
				await get_tree().process_frame
				t0 = Time.get_ticks_usec()
		t["room"] = room_of.get(rkey, [])
		rng.seed = hash([t.path[0], snappedf(float(t.start), 0.1)])     # v1.278: who it is, the same every day
		t["look"] = Color(rng.randf(), rng.randf(), rng.randf(), 0.0)
		t["who"] = "woman" if rng.randf() < (0.65 if str(t.get("why", "")) == "water" else 0.35) else "man"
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
		for side in 2:
			var nn := n if side == 0 else -n
			var got := 0.0
			for a: float in [0.75, 0.5, 0.25, 0.0, -0.25, -0.5, -0.8]:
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
					out.append({"from": store, "to": h.m, "units": int(H.get("site_units", 6)), "why": "site"})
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
			if RealCarry.on:                                     # RC5: good by good, so each run knows what it carries and can show its number
				for g in Records.keys([tid]):
					if str(g) == "coin":
						continue
					var by: Dictionary = Records.latest_by([tid], str(g))
					var up := int(by.get("route_in", 0)) + int(by.get("founding_in", 0)) if w == "dock" else int(by.get("ship_in", 0))
					var down := absi(int(by.get("route_out", 0))) + absi(int(by.get("founding_out", 0))) if w == "dock" else absi(int(by.get("ship_out", 0)))
					if up > 0:
						out.append({"from": at, "to": store, "units": up, "why": "boat", "good": str(g)})
					if down > 0:
						out.append({"from": store, "to": at, "units": down, "why": "boat", "good": str(g)})
				continue
			if int(landed[w]) > 0:
				out.append({"from": at, "to": store, "units": int(landed[w]), "why": "boat"})
			if int(loaded[w]) > 0:
				out.append({"from": store, "to": at, "units": int(loaded[w]), "why": "boat"})
	if bool(H.get("founding", true)):
		for sv in field.services:
			if sv.has("site") and int(sv.site.get("from", -1)) == tid and not bool(sv.site.get("boat", false)):
				out.append({"from": b.at, "to": sv.at, "units": int(H.get("founding_units", 6)), "why": "founding"})
	return out


## RC3: the carriers the live rules move (LiveView hands them over each frame): drawn as the same walking figures, whether
## or not the other people are switched on. [{"kind": people / child / mule / cart, "w": as Movers.where gives, "aside",
## "look", "tall", "who", "step"}]
var guests: Array = []


func _process(_delta: float) -> void:
	visible = (on or not guests.is_empty()) and Play.on
	if not visible or field == null:
		return
	if on and dirty and not _building and (not PlotField.spread or field._steps.is_empty()):   # v1.278: once the town itself has been drawn
		_build()
	if trips.is_empty() and guests.is_empty():
		return
	var t0 := Time.get_ticks_usec()
	var now := Coin.clock                                    # v1.277: seconds, so that nobody runs when the night goes by quickly
	var put := {}                                            # [kind, moment of the walk] -> [place, colours, ...]
	_out = {"people": 0, "mule": 0, "cart": 0}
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
		var up := 0.0
		var f := 0
		var basis := Basis(Vector3.UP, atan2(d.x, d.y))
		if walkers.is_empty():
			up = float(Movers.cfg[kind].size[1]) * 0.5
		else:
			var room: PackedFloat32Array = t.room[1 if bool(w.back) else 0]
			at += Vector2(-d.y, d.x) * minf(float(t.aside), lerpf(room[int(w.i) - 1], room[int(w.i)], float(w.u)))   # each keeps to their own side of the lane, off the walls
			if kind != "people":
				basis = basis * Basis(Vector3.RIGHT, -atan(clampf(float(w.slope), -0.5, 0.5)))
			else:
				kind = t.who
				basis = basis.scaled(Vector3.ONE * float(t.tall))
			var n: int = walkers[kind].frames.size() - 1
			f = n if bool(w.still) else int(fposmod(float(w.walked) / float(walkers[kind].stride) + float(t.step), 1.0) * n) % n
		var key := [kind, f]
		if not put.has(key):
			put[key] = []
		put[key].append(Transform3D(basis, Vector3(at.x, float(w.y) + up, at.y)))
		put[key].append(t.look)
	for g in guests:                                         # RC3: the live carriers
		var w: Dictionary = g.w
		var kind: String = g.kind
		var d: Vector2 = w.dir
		var out_by := float(g.aside)
		if w.has("room"):                                     # W1: off the stalls and walls, as everybody else
			var room: PackedFloat32Array = w.room[1 if bool(w.back) else 0]
			out_by = minf(out_by, lerpf(room[int(w.i) - 1], room[int(w.i)], float(w.u)))
		var at: Vector2 = (w.at as Vector2) + Vector2(-d.y, d.x) * out_by
		var up := 0.0
		var f := 0
		var basis := Basis(Vector3.UP, atan2(d.x, d.y))
		if walkers.is_empty():
			kind = "people" if kind == "child" else kind
			up = float(Movers.cfg[kind].size[1]) * 0.5
		else:
			if kind in ["people", "child"]:
				kind = str(g.who)
				basis = basis.scaled(Vector3.ONE * float(g.tall))
			else:
				basis = basis * Basis(Vector3.RIGHT, -atan(clampf(float(w.slope), -0.5, 0.5)))
			var n: int = walkers[kind].frames.size() - 1
			f = n if bool(w.still) else int(fposmod(float(w.walked) / (float(walkers[kind].stride) * float(g.tall)) + float(g.step), 1.0) * n) % n
		var key := [kind, f]
		if not put.has(key):
			put[key] = []
		put[key].append(Transform3D(basis, Vector3(at.x, float(w.y) + up, at.y)))
		put[key].append(g.look)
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
	frame_us = Time.get_ticks_usec() - t0


var _out := {"people": 0, "mule": 0, "cart": 0}
## How many movers are out now, by kind.
func counts() -> Dictionary:
	return _out
