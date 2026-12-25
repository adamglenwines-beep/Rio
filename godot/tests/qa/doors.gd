extends "res://tests/qa/layouts.gd"
## X1, X2 (25 Dec 2026): every house door with its height over the lane, on a saved game or on made-up streets of the hilly island.
##   godot --headless --path godot -- --play --nostages --qa=res://tests/qa/doors.gd --qasave=late
##   godot --headless --path godot -- --play --plotdraw --askplots --nostages --qa=res://tests/qa/doors.gd --streets=40
## and COUNTS, from what is really drawn, how many of the ways up run into a lane's middle, another door, a window, a drainpipe, a cellar door, a
## neighbour's wall or somebody else's steps. --lift: every house of the streets stands up to 2.3 m higher than it would, so that there are many
## hundred stairs of every height to look at (few doors are high by themselves). Clashes are listed with --each.
## --stay (with --streets): first only every second house stands, then the others are built too: does any way up of the first ones change?
## --walkers: do people, mules or carts who pass a door walk through its steps, and how deep? (counted along every trip of the day)
## Flags: --each (a line for every door that is not level)  --seed=1  --oldstairs --oldlowstep (the stairs of v1.383)

var all := []
var hits := {}                         # what is run into -> how many ways up do
var ups := 0                           # how many ways up there are
var by_kind := {}
var none := 0                          # doors left without a way up
var walled := 0                        # doors with another building right in front of them: they get nothing
var where_now := ""


func run(main) -> void:
	m = main
	f = m.field
	DoorStepsView.keep = true
	m.get_viewport().disable_3d = true
	Growth.speed = "slow"
	Play.ready()
	Play.cfg["autosave"] = false
	for i in 10:
		await m.get_tree().process_frame
	f.finish_steps()
	if QA.has("stay"):
		await _stay(int(QA.arg("streets")))
		m.get_tree().quit(0)
		return
	if QA.arg("streets") == "":
		if QA.has("lift"):
			lift_all(f, 5)
		f._draw_steps()                                          # (drawn before `keep` was set: once more, so that every piece is known)
		_note("save")
		_count()
	else:
		await _streets(int(QA.arg("streets")))
	_say(all)
	print("Ways up: %d (%s); %d doors without one, %d behind another building. In the way of: %s" % [ups, str(by_kind), none, walled, str(hits)])
	if QA.has("walkers"):
		await _walkers()
	m.get_tree().quit(0)


func _streets(n: int) -> void:
	f.new_game()
	f.finish_steps()
	f.after_refresh = Callable()
	var rng := RandomNumberGenerator.new()
	for i in n:
		var lay := _layout(KINDS[i % KINDS.size()], rng, i)
		_stand_all(lay)
		where_now = "%d %s" % [i, KINDS[i % KINDS.size()]]
		if QA.has("lift"):
			lift_all(f, i)
		_note(where_now)
		_count()
		await _frames(1)


## The layout planned, every plot of it approved, and a family in each house at once.
func _stand_all(lay: Dictionary) -> int:
	Play.approved.clear()
	Play.approved_town.clear()
	Play.homes.clear()
	Play.fixed.clear()
	_plan(lay, "as drawn")
	f.zd_approve_all()
	f.finish_steps()
	for h in f._planned:
		if str(h.get("kind", "")) != "annex":
			Play.homes[Play.plot_id(h)] = 1
	f.refresh()
	f.finish_steps()
	f.refresh(false)
	f.finish_steps()
	return f.house_nodes.size()


## Every door of the houses that stand: its height over the lane as _draw_steps works it out.
func _note(where: String) -> void:
	var gh: float = Kit.dim("ground_h")
	var uh: float = Kit.dim("upper_h")
	for h in f.plots.houses:
		if not f.house_nodes.has(h.key) or not (f.house_nodes[h.key] as Node).has_meta("info"):
			continue
		var info: Dictionary = f.house_nodes[h.key].get_meta("info")
		for i in mini((info.walls as Array).size(), (h.local as Array).size()):
			var w: Dictionary = f._wall(h, i)
			for bay in info.walls[i].bays:
				var upf: int = bay.get("door_floor", 0)
				if not (bay.ground in ["door", "archdoor"]) and upf == 0:
					continue
				var at: Vector2 = (w.p as Vector2) + (w.dir as Vector2) * float(bay.u)
				var fy: float = float(h.floor_y) + (gh + uh * (upf - 1) if upf > 0 else 0.0)
				all.append({"where": where, "town": int(h.get("town", 0)), "at": at, "out": w.out, "fy": fy, "drop": fy - f._pave_y(at + (w.out as Vector2) * 1.15), "upf": upf, "seed": int(h.seed), "h": h, "face": w.face, "kind": h.kind})


func _say(list: Array) -> void:
	var bands := [[-99.0, -0.12], [-0.12, 0.05], [0.05, 0.08], [0.08, 0.2], [0.2, 0.4], [0.4, 0.62], [0.62, 0.8], [0.8, 1.2], [1.2, 1.7], [1.7, 99.0]]
	var by := {}
	for d in list:
		var k := "%s town %d" % ["streets" if QA.arg("streets") != "" else str(d.where), d.town]
		if not by.has(k):
			by[k] = bands.map(func(_b): return 0) + [0]
		for i in bands.size():
			if d.drop >= bands[i][0] and d.drop < bands[i][1]:
				by[k][i] += 1
		by[k][-1] += int(d.upf > 0)
		if QA.has("each") and d.drop >= 0.05:
			print("  door %s: %.1f,%.2f,%.1f yaw %.0f drop %.2f floor %d %s %s seed %d" % [d.where, d.at.x, d.fy, d.at.y, rad_to_deg(atan2(d.out.x, d.out.y)), d.drop, d.upf, d.face, d.kind, d.seed])
	print("Doors by height over the lane (m): " + ", ".join(bands.map(func(b): return "%.2f to %.2f" % b)) + ", on an upper floor")
	for k in by:
		print("  %s: %s" % [k, str(by[k])])


## Every house so much higher (its own number), with its foot and its steps drawn again.
static func lift_all(field, seed: int, by := {}) -> void:
	for h in field.plots.houses:
		var own: Dictionary = field.plots.houses[h.owner] if str(h.get("kind", "")) == "annex" and h.has("owner") else h
		var up := float(by.get(own.key, 0.0)) if not by.is_empty() else float(absi(hash([int(own.seed), seed, "lift"])) % 1000) / 1000.0 * 2.3
		h.floor_y += up
		if field.house_nodes.has(h.key):
			(field.house_nodes[h.key] as Node3D).position.y += up
	field._draw_bases()
	field._draw_steps()


## Every piece of the steps with its place. (Without a window the engine forgets what is in its batches, so the old way's are worked out from its own sums.)
func _step_pieces() -> Array:
	if DoorSteps.on():
		return f.door_steps.drawn
	var out := []
	for e in f.door_steps.old_pieces:
		out.append([Kit.mesh("steps", e[0]), e[1], e[0]])
	return out


## The blocks that are really drawn, each told by which door it belongs to: [[block, door number], ...].
func _drawn(doors: Array) -> Array:
	var out := []
	for e0 in _step_pieces():
		var mesh: Mesh = e0[0]
		if str(e0[2]).contains("Threshold"):
			continue
		var bb := mesh.get_aabb()
		for t: Transform3D in [e0[1]]:
			var rail: bool = str(e0[2]) == "StairRails"
			var parts := 1
			if rail:
				parts = maxi(1, ceili(t.basis.z.length() / 0.12))
			for k in parts:
				var a := AABB(bb.position + Vector3(0, 0, bb.size.z * k / parts), Vector3(bb.size.x, bb.size.y, bb.size.z / parts))
				var c := t * a.get_center()
				var hx := 0.0
				var hz := 0.0
				var hy := 0.0
				var dx := Vector2(t.basis.x.x, t.basis.x.z)
				var dz := Vector2(t.basis.z.x, t.basis.z.z)
				var d := dx.normalized() if dx.length() > 0.001 else (dz.normalized().orthogonal() if dz.length() > 0.001 else Vector2(1, 0))
				for q in 3:
					var e: Vector3 = t.basis[q] * a.size[q] * 0.5
					hx += absf(Vector2(e.x, e.z).dot(d))
					hz += absf(Vector2(e.x, e.z).dot(d.orthogonal()))
					hy += absf(e.y)
				var c2 := Vector2(c.x, c.z)
				var under: float = f._pave_y(c2) - 0.05          # (what is under the ground is in nobody's way)
				var best := -1
				for j in doors.size():
					if e0.size() > 3:                                 # (it says itself whose it is)
						if (doors[j].at as Vector2).distance_to(f.door_steps.list[e0[3]][0].at) < 0.01 and int(doors[j].upf) == int(f.door_steps.list[e0[3]][0].upf):
							best = j
					elif absf(c.y - float(doors[j].fy)) < 4.5 and (best < 0 or c2.distance_squared_to(doors[j].at) < c2.distance_squared_to(doors[best].at)):
						best = j
				out.append([DoorSteps.box(c2, d, hx, hz, maxf(c.y - hy, under), c.y + hy, "rail" if rail else "step"), best])
	return out


## What stands on the houses' walls, from their own shapes: doors (with the ground in front of them), windows, shutters, drainpipes, lamps.
func _on_walls() -> Array:
	var kinds := {}
	for id in Kit.pieces:
		var k := str(id)
		var what := ""
		if k.contains("_ground") and (k.begins_with("door") or k.begins_with("archdoor") or k.begins_with("shop") or k.begins_with("boat")):
			what = "door"
		elif k.begins_with("shutter"):
			what = "shutter"
		elif k == "drainpipe":
			what = "pipe"
		elif k == "walllamp":
			what = "lamp"
		if what != "":
			for nd in Kit.pieces[id].nodes:
				kinds[Kit.mesh(k, nd)] = what
	kinds[Kit.mesh("base_door", "Door")] = "cellar"
	var out := []
	var add := func(n: MeshInstance3D, what: String) -> void:
		var t: Transform3D = n.global_transform
		var bb := n.mesh.get_aabb()
		var c := t * bb.get_center()
		var d := Vector2(t.basis.x.x, t.basis.x.z).normalized()
		out.append(DoorSteps.box(Vector2(c.x, c.z), d, bb.size.x * t.basis.x.length() * 0.5, bb.size.z * 0.5, c.y - bb.size.y * 0.5, c.y + bb.size.y * 0.5, what))
	for key in f.house_nodes:
		if not (f.house_nodes[key] as Node).has_meta("info"):
			continue
		for w in f.house_nodes[key].get_meta("info").walls:
			if str(w.faces) == "party":
				continue
			for bay in w.bays:                                     # the ground in front of every door, half a metre deep and as wide as its opening
				if str(bay.ground) in ["door", "archdoor", "shop", "boat"]:
					var at: Vector3 = (w.node as Node3D).global_transform * Vector3(float(bay.u), 0, 0.24)
					var d3: Vector3 = (w.node as Node3D).global_transform.basis.x
					out.append(DoorSteps.box(Vector2(at.x, at.z), Vector2(d3.x, d3.z).normalized(), DoorStepsView.half_of(bay), 0.22, at.y + 0.03, at.y + 1.9, "door"))
			for n in (w.node as Node).get_children():
				if n is MeshInstance3D and kinds.has(n.mesh) and kinds[n.mesh] != "door":
					add.call(n, kinds[n.mesh])
	for n in f.base_kit.get_children():
		if n is MeshInstance3D and kinds.has(n.mesh) and not n.is_queued_for_deletion() and n.visible:
			add.call(n, "cellar")
	return out


## How far a spot is from the middle of the nearest lane (its own sum, not the game's).
func _away(p: Vector2) -> float:
	var best := 99.0
	for l in f.plots.lines:
		var pts: PackedVector2Array = l.pts
		if pts.size() < 2:
			continue
		for i in range(1, pts.size()):
			if pts[i].distance_squared_to(p) < 16.0:
				best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, pts[i - 1], pts[i])))
	return best


func _count() -> void:
	var doors := all.filter(func(d): return d.where == (where_now if where_now != "" else "save") and d.drop >= (0.05 if StoneRun.on("lowstep") else 0.08))
	if doors.is_empty():
		return
	var got := doors.map(func(_d): return {})
	var have := doors.map(func(_d): return false)
	var walls := _on_walls()
	var drawn := _drawn(doors)
	var inner := []                                            # the houses, 12 cm in from their walls
	for h in f.plots.houses:
		var p := Geometry2D.offset_polygon(PackedVector2Array(h.poly), -0.12)
		if not p.is_empty():
			inner.append([p[0], h.c, float(h.floor_y) + 3.0])
	for e in drawn:
		var b: Dictionary = e[0]
		var j: int = e[1]
		if j < 0:
			continue
		have[j] = have[j] or b.what == "step"
		for s: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			for z: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:            # (all over it: a lane may run right under the steps, close to the wall)
				if _away(b.c + (b.d as Vector2) * float(b.hx) * s + (b.d as Vector2).orthogonal() * float(b.hz) * z) < 0.56:
					got[j]["the lane's middle"] = true
		for w in walls:
			if (w.c as Vector2).distance_squared_to(b.c) < 9.0 and DoorSteps.into(b, w) > 0.04:
				got[j][str(b.what) + " in " + str(w.what)] = true
		for h in inner:
			if (h[1] as Vector2).distance_squared_to(b.c) < 200.0 and float(b.y1) < float(h[2]):
				var me := PackedVector2Array([b.c - b.d * b.hx - b.d.orthogonal() * b.hz, b.c + b.d * b.hx - b.d.orthogonal() * b.hz, b.c + b.d * b.hx + b.d.orthogonal() * b.hz, b.c - b.d * b.hx + b.d.orthogonal() * b.hz])
				for q in Geometry2D.intersect_polygons(me, h[0]):
					if absf(PlotDraw._area(q)) > 0.01:
						got[j]["a house's wall"] = true
		for e2 in drawn:
			if e2[1] > j and (e2[0].c as Vector2).distance_squared_to(b.c) < 9.0 and DoorSteps.into(b, e2[0]) > 0.05:
				got[j]["others' steps"] = true
				if QA.has("why"):
					print("    door %d into door %d by %.2f m: %s %s" % [j, e2[1], DoorSteps.into(b, e2[0]), str(b), str(e2[0])])
	for j in doors.size():
		if not have[j] and f.door_steps._walled_up({"at": doors[j].at, "out": doors[j].out, "h": doors[j].h}):
			walled += 1
			continue
		ups += 1
		none += int(not have[j])
		for k in got[j]:
			hits[k] = int(hits.get(k, 0)) + 1
		if not got[j].is_empty() and QA.has("each"):
			print("  clash %s: door at %.1f,%.2f,%.1f drop %.2f: %s" % [doors[j].where, doors[j].at.x, doors[j].fy, doors[j].at.y, doors[j].drop, str(got[j].keys())])
	for e in f.door_steps.list:
		by_kind[e[1].kind] = int(by_kind.get(e[1].kind, 0)) + 1
		if float(e[1].bad) > 0.0:
			by_kind["did not fit"] = int(by_kind.get("did not fit", 0)) + 1
			if QA.has("each"):
				print("  no fit: door at %.1f,%.1f drop %.2f %s bad %.2f" % [e[0].at.x, e[0].at.y, e[0].drop, e[1].kind, e[1].bad])


## What a way up looks like, in words, to compare.
func _looks(e: Array) -> String:
	var S: Dictionary = e[1]
	if S.kind == "low":
		return "low, %d rows, %.2f out, %.2f half" % [S.rows.size(), S.rows[-1].front, S.rows[-1].half]
	return "%s, %s, %d parts, landing %.2f, %.2f out" % [S.kind, "one way" if S.sgn > 0.0 else "the other", S.parts.size(), S.parts[0].wide, S.deep] if S.kind in ["plain", "rail"] else str(S.kind)


## Every second house stands first; then the others are built: what the first ones had must stay, also after everything else is forgotten (a load).
func _stay(n: int) -> void:
	f.new_game()
	f.finish_steps()
	f.after_refresh = Callable()
	var rng := RandomNumberGenerator.new()
	var seen := 0
	var changed := 0
	for i in n:
		_stand_all(_layout(KINDS[i % KINDS.size()], rng, i))
		if QA.has("lift"):
			lift_all(f, i)
		DoorSteps.reset()
		f.door_steps.forget()
		var every: Dictionary = f.house_nodes.duplicate()
		for h in f.plots.houses:
			if absi(hash([int(h.seed), "half"])) % 2 == 1:
				f.house_nodes.erase(h.key)
		f._draw_steps()
		var was := {}
		for e in f.door_steps.list:
			was[e[0].key] = _looks(e)
		for k in every:
			f.house_nodes[k] = every[k]
		for turn in 2:
			if turn == 1:                                          # as after a save and a load: only what the save holds is left
				DoorSteps.kept = bytes_to_var(var_to_bytes(SaveGame._clean(DoorSteps.kept)))
				f.door_steps.forget()
			f._draw_steps()
			var now := {}
			for e in f.door_steps.list:
				now[e[0].key] = _looks(e)
			for k in was:
				seen += int(turn == 0)
				if now.get(k, "") != was[k]:
					changed += 1
					print("  changed on street %d%s: %s -> %s" % [i, " after a load" if turn == 1 else "", was[k], now.get(k, "nothing")])
		await _frames(1)
	print("Staying: %d ways up of houses that stood first; %d changed when the others were built or after a load" % [seen, changed])


## Every trip of the day, felt every 10 cm: how deep does somebody walk in the steps of a door?
func _walkers() -> void:
	f.movers.on = true
	f.movers.dirty = true
	await f.movers._build()
	for i in 200:
		await m.get_tree().process_frame
	var deep := {}
	var worst := []
	var fast := 0.0
	for t in f.movers.trips:
		var go := float(t.len) / maxf(0.1, float(t.speed))
		var bad := 0.0
		var where := Vector2.ZERO
		for back in [false, true]:
			var s := 0.0
			while s < float(t.len):
				var x := Movers.where(t, float(t.start) + (s / float(t.len) * go if not back else go * 2.0 + float(t.stay) - s / float(t.len) * go))
				s += 0.1
				if not bool(x.seen):
					continue
				var d: Vector2 = x.dir
				var room: PackedFloat32Array = t.room[1 if bool(x.back) else 0]
				var p: Vector2 = (x.at as Vector2) + Vector2(-d.y, d.x) * minf(float(t.aside), lerpf(room[int(x.i) - 1], room[int(x.i)], float(x.u)))
				var h: float = f.door_steps.height(p)
				if is_finite(h) and h - float(x.y) > bad:
					bad = h - float(x.y)
					where = p
		for i in range(1, (t.path as PackedVector2Array).size()):
			if t.cum[i] - t.cum[i - 1] > 0.05:
				fast = maxf(fast, t.path[i].distance_to(t.path[i - 1]) / (t.cum[i] - t.cum[i - 1]))
		var k := "%s: %s" % [t.kind, "clear" if bad < 0.1 else ("up to 20 cm" if bad < 0.2 else ("up to 40 cm" if bad < 0.4 else "deeper"))]
		deep[k] = int(deep.get(k, 0)) + 1
		if bad >= 0.1:
			worst.append([snappedf(bad, 0.01), t.kind, where, t.get("why", "")])
	worst.sort_custom(func(a, b): return a[0] > b[0])
	print("Walkers: %d trips, in the steps: %s; the quickest bit %.2f times the usual pace" % [f.movers.trips.size(), str(deep), fast])
	for q in worst.slice(0, 12):
		print("  deep: ", q)
