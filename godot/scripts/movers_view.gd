class_name MoversView
extends Node3D
## Follow-on D (v1.154): draws the placeholder movers (Movers has the rules) as three MultiMeshes,
## one draw each: people brown, mules red, carts black. The day's trips are worked out again when the
## town changes (`dirty`) and the blocks moved every frame from the hour of the day.

static var on := false                 # Menu: Movers (off by default until Adam has seen it); flag --movers

var field: PlotField
var dirty := true
var trips: Array = []
var _mm := {}                          # kind -> MultiMeshInstance3D
var build_ms := 0
var frame_us := 0                      # the last frame's update, in microseconds (for the report)


func _ready() -> void:
	Movers.ready()
	for kind in ["people", "mule", "cart"]:
		var C: Dictionary = Movers.cfg[kind]
		var box := BoxMesh.new()
		box.size = Vector3(float(C.size[0]), float(C.size[1]), float(C.size[2]))
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(C.colour[0], C.colour[1], C.colour[2])
		mat.roughness = 0.9
		box.material = mat
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = box
		mm.instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.name = "Movers_" + kind
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mi)
		_mm[kind] = mi


func _build() -> void:
	var t0 := Time.get_ticks_msec()
	trips = []
	var hh: Households = field.households
	var town: Dictionary = field.households_town()
	hh.set_lanes(town.lanes, Households.piazzas_of(town.services))   # R3: movers cross the paving too
	for tid in Towns.ids():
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
				if k < stalls.size() and int(stalls[k].service) < idx.size() and int(so.gave[gk]) > 0:
					deliveries.append({"from": field.services[idx[int(so.service)]].at, "to": field.services[idx[int(stalls[k].service)]].at, "units": int(so.gave[gk])})
		for dv0 in deliveries:
			dv0["why"] = "store"
		deliveries.append_array(extra_hauls(tid, idx))          # v1.165: building sites, boats, a new town's site
		var tally: Dictionary = work.get("carry", {})
		trips.append_array(Movers.day(hh, houses, sellers, deliveries, {"mules": int(tally.get("mules", 0)), "carts": int(tally.get("carts", 0))}, 7 + tid))
	var ys_of := {}                                           # one height list per way (trips share ways)
	for t in trips:
		var key: int = hash(t.path)
		if not ys_of.has(key):
			var ys := PackedFloat32Array()
			for q in (t.path as PackedVector2Array):
				ys.append(field.height(q.x, q.y))
			ys_of[key] = ys
		t["ys"] = ys_of[key]
	build_ms = Time.get_ticks_msec() - t0
	dirty = false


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
			if int(landed[w]) > 0:
				out.append({"from": at, "to": store, "units": int(landed[w]), "why": "boat"})
			if int(loaded[w]) > 0:
				out.append({"from": store, "to": at, "units": int(loaded[w]), "why": "boat"})
	if bool(H.get("founding", true)):
		for sv in field.services:
			if sv.has("site") and int(sv.site.get("from", -1)) == tid and not bool(sv.site.get("boat", false)):
				out.append({"from": b.at, "to": sv.at, "units": int(H.get("founding_units", 6)), "why": "founding"})
	return out


func _process(_delta: float) -> void:
	visible = on and Play.on
	if not visible or field == null:
		return
	if dirty:
		_build()
	if trips.is_empty():
		return
	var t0 := Time.get_ticks_usec()
	var now := Coin.clock                                    # v1.277: seconds, so that nobody runs when the night goes by quickly
	var n := {"people": 0, "mule": 0, "cart": 0}
	var mms := {}
	var halves := {}
	for kind in _mm:
		mms[kind] = (_mm[kind] as MultiMeshInstance3D).multimesh
		halves[kind] = float(Movers.cfg[kind].size[1]) * 0.5
		if (mms[kind] as MultiMesh).instance_count < trips.size():
			(mms[kind] as MultiMesh).instance_count = trips.size()   # the most that could ever be out at once
	for t in trips:
		if now < float(t.start) or now > float(t.end):            # not out now: skipped without a call
			continue
		var w := Movers.where(t, now)
		if not bool(w.seen):
			continue
		var kind: String = t.kind
		var at: Vector2 = w.at
		var d: Vector2 = w.dir
		(mms[kind] as MultiMesh).set_instance_transform(int(n[kind]), Transform3D(Basis(Vector3.UP, atan2(d.x, d.y)), Vector3(at.x, float(w.y) + float(halves[kind]), at.y)))
		n[kind] = int(n[kind]) + 1
	for kind in mms:
		(mms[kind] as MultiMesh).visible_instance_count = int(n[kind])
	frame_us = Time.get_ticks_usec() - t0


## How many movers are out now, by kind.
func counts() -> Dictionary:
	var out := {}
	for kind in _mm:
		out[kind] = (_mm[kind] as MultiMeshInstance3D).multimesh.visible_instance_count
	return out
