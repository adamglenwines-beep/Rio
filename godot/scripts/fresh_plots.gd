extends RefCounted
## C1 (v1.354): the scripted player's hand on the Plots tool, for the fresh-start game played the way Adam plays (Draw plots on, no
## suggestions unless asked for; scripts/fresh_start.gd). It looks along the town's lanes for free ground, nearest the well first, clicks a
## shape round it on the ground, ticks it, and approves what the game planned with the big hammer, all with the real mouse and keys
## (main.gd's _in_click, _in_key and _in_press). It never calls the tool's own code: so when a click, the tick or the hammer does nothing,
## no house comes, and `broke` says what did not answer.
##
## Where to draw is worked out from the lanes and from what stands beside them, so it stays right when a lane or the planner changes.
## Nothing here counts on how many houses a shape gets. Numbers and what they mean: data/fresh_start.json -> drawn.

var m                                  # main.gd: the mouse, the keys and the camera
var f: PlotField
var cfg := {}                          # data/fresh_start.json -> drawn
var broke := ""                        # what the tool did not do that it must ("" = it did everything): the game is broken for whoever draws plots
var shapes := 0                        # shapes ticked
var homes := 0                         # houses approved with the hammer
var approved := {}                     # those houses: plot id -> the outline it was planned with
var empty := 0                         # shapes in which no house was planned (binned again)
var clicks := 0                        # clicks on the ground
var said := ""                         # what the game said about the last shape with no house
var ms := 0                            # how long the drawing took, all told
var say := false                       # --freshsay: a line for every shape
var _empty_run := 0                    # shapes with no house, one after another
var _tried := []                       # those shapes: nobody draws on the same ground twice
var walls := 0                         # K7: terrace walls built


## Free places in a town: homes approved that nobody lives in yet.
func room(tid: int) -> int:
	return int(Play.room_by.get(tid, 0))


## Draw and approve until the town has `free` free places. Returns "" or why it did not come to that.
func draw(tid: int, free: int) -> String:
	var t0 := Time.get_ticks_msec()
	var why := ""
	var n := 0
	var cam = m.cam                                           # he looks at what he draws, and afterwards where he looked before
	var view := {"target": cam.target, "yaw": rad_to_deg(cam.yaw), "pitch": rad_to_deg(cam.pitch), "dist": cam.dist, "fov": cam.fov}
	while broke == "" and room(tid) < free:
		if n >= int(cfg.shapes_most):
			why = "%d shapes drawn in one go and still not enough" % n
			break
		var part := next_part(tid, free - room(tid))
		if part.is_empty():
			why = "no free ground left beside the lanes of %s%s" % [str(Towns.book(tid).name), "" if said == "" else "; the last shape that got no house: %s" % said]
			break
		n += 1
		var had := homes
		await _shape(tid, part)
		if say:
			print("Fresh start:   a shape along %d m of lane %d%s: %d house%s; the game says: %s; clicked %s" % [int(part.b - part.a), int(part.li), "" if (part.over as Array).is_empty() else ", over it to its other side (%d m)" % int(part.over[1] - part.over[0]), homes - had, "" if homes - had == 1 else "s", str(f.note), " ".join(PackedStringArray((part.spots as Array).map(func(q): return "(%.1f, %.1f)" % [q.x, q.y])))])
	if broke == "":
		await _put_away()
	if n > 0:
		cam.set_view(view)
	ms += Time.get_ticks_msec() - t0
	return why


# ---------------------------------------------------------------- where to draw

## The next part of a lane to draw along, the one nearest the town's well, about long enough for `need` more houses: {"li", "side", "a", "b"
## (metres along the lane), "over" (a shape that goes over the lane: from where to where on its other side; else []), "d", "spots" (what to
## click)}, or {} when no ground is left.
func next_part(tid: int, need: int) -> Dictionary:
	var well: Vector2 = Towns.book(tid).at
	var taken := _taken()
	var both := shapes % int(cfg.over_lane_every) == int(cfg.over_lane_every) - 1   # every so many shapes one goes over the lane and takes both its sides
	var most := clampf(need * float(cfg.along_each) * (0.5 if both else 1.0), float(cfg.along_some), float(cfg.along_most))
	var best := {}
	for li in f.plots.lines.size():
		var free := {}
		for side in [1.0, -1.0]:
			free[side] = _free_along(li, side, taken, tid)
		for side in [1.0, -1.0]:
			for run in _runs(free[side]):
				var p := _nearest_part(li, run, well, most)
				if not best.is_empty() and float(p.d) >= float(best.d) - 0.01:
					continue
				p["li"] = li
				p["side"] = side
				p["over"] = _over(free[-side], p.a, p.b) if both else []
				p["spots"] = _spots(p)
				if (p.spots as Array).size() >= 3:
					best = p
	return best


## Metre by metre along a lane: is the ground beside it free on this side, and could a house stand there?
func _free_along(li: int, side: float, taken: Array, tid: int) -> Array:
	var ln: Dictionary = f.plots.lines[li]
	var out := []
	for s in int(float(ln.cum[ln.cum.size() - 1])) + 1:
		out.append(_free_at(li, float(s), side, taken, tid))
	return out


func _free_at(li: int, along: float, side: float, taken: Array, tid: int) -> bool:
	for out in cfg.look_out:
		var p := beside(li, along, side, float(out))
		if Island.which(p.x, p.y) < 0 or PlotField.height(p.x, p.y) < float(cfg.dry_m):
			return false                                         # the shore
		if float(f.plots.nearest(p).dist) < f.plots.half_w + float(out) - 0.4:
			return false                                         # another lane runs there
		for q in taken:
			if (q.box as Rect2).has_point(p) and Geometry2D.is_point_in_polygon(p, q.poly):
				return false
	if _too_steep(beside(li, along, side, 0.0), beside(li, along, side, 4.0)):
		return false
	return f.owner_town(beside(li, along, side, 1.0), true) == tid


## As the planner has it (data/plots.json -> slope): too steep for any house, and anybody sees that it is.
func _too_steep(edge: Vector2, c: Vector2) -> bool:
	var S: Dictionary = f.plots.cfg.get("slope", {})
	if S.is_empty():
		return false
	var most := float(S.too_steep)
	var IL: Dictionary = S.get("inland", {})
	if not IL.is_empty() and PlotField.height(edge.x, edge.y) > float(IL.get("from_height", 6.0)):
		most = float(IL.get("too_steep", most))
	var gx := (PlotField.height(c.x + 2.0, c.y) - PlotField.height(c.x - 2.0, c.y)) / 4.0
	var gz := (PlotField.height(c.x, c.y + 2.0) - PlotField.height(c.x, c.y - 2.0)) / 4.0
	return Vector2(gx, gz).length() > most


## What stands on the ground: piazzas, buildings, houses and approved plots, and the shapes that got no house.
func _taken() -> Array:
	var out := []
	for q in f.zd_obstacles() + _tried:
		if (q as PackedVector2Array).size() >= 3:
			out.append({"poly": q, "box": PlotDraw._bb(q)})
	return out


## The free stretches in a row of metres, each at least so long: [[from, to]].
func _runs(free: Array) -> Array:
	var out := []
	var from := -1
	for s in free.size() + 1:
		var ok: bool = s < free.size() and bool(free[s])
		if ok and from < 0:
			from = s
		elif not ok and from >= 0:
			if s - 1 - from >= int(cfg.along_least):
				out.append([float(from), float(s - 1)])
			from = -1
	return out


## The longest free stretch of the lane's other side between a and b: [from, to], or [].
func _over(free: Array, a: float, b: float) -> Array:
	var best := []
	for run in _runs(free):
		var r := [maxf(run[0], a), minf(run[1], b)]
		if r[1] - r[0] >= float(cfg.along_least) and (best.is_empty() or r[1] - r[0] > best[1] - best[0]):
			best = r
	return best


## The part of a free stretch nearest the well, no longer than `most`.
func _nearest_part(li: int, run: Array, well: Vector2, most: float) -> Dictionary:
	var at: float = run[0]
	var d := INF
	for s in range(int(run[0]), int(run[1]) + 1):
		var e := beside(li, float(s), 1.0, -f.plots.half_w).distance_to(well)
		if e < d - 0.01:
			d = e
			at = float(s)
	if float(run[1]) - float(run[0]) <= most + float(cfg.along_least):   # (a rest too short for a shape of its own goes with it)
		return {"a": run[0], "b": run[1], "d": d}
	var a := clampf(at - most * 0.5, float(run[0]), float(run[1]) - most)
	return {"a": a, "b": a + most, "d": d}


## A spot beside a lane: so many metres from its start, and so many out from its edge.
func beside(li: int, along: float, side: float, out: float) -> Vector2:
	var ln: Dictionary = f.plots.lines[li]
	var cum: PackedFloat32Array = ln.cum
	var k := clampi(cum.bsearch(along), 1, cum.size() - 1)
	var t := clampf((along - cum[k - 1]) / maxf(cum[k] - cum[k - 1], 0.001), 0.0, 1.0)
	var at := (ln.pts[k - 1] as Vector2).lerp(ln.pts[k], t)
	var n := (ln.nrm[k - 1] as Vector2).lerp(ln.nrm[k], t).normalized()
	return at + n * side * (f.plots.half_w + out)


## The corners to click. Along one side: two on the lane's edge (the tool follows a bend between them by itself), then the back, with a point
## more where the lane bends. Over the lane: the backs of both sides, and the four spots where the shape goes over the lane when one side is
## longer than the other; the tool cuts the lane out and makes two shapes of it.
func _spots(p: Dictionary) -> Array:
	var li: int = p.li
	var side: float = p.side
	for deep in cfg.deep:                                     # (less deep on the inside of a sharp bend, where the back would cross itself)
		var pts := []
		if not (p.over as Array).is_empty():
			pts = _back(li, side, p.a, p.b, float(deep))
			var over := _back(li, -side, p.over[0], p.over[1], float(deep))
			over.reverse()
			if absf(p.over[1] - p.b) > 1.0:
				pts.append_array([beside(li, p.b, side, 0.1), beside(li, p.over[1], -side, 0.1)])
			pts.append_array(over)
			if absf(p.over[0] - p.a) > 1.0:
				pts.append_array([beside(li, p.over[0], -side, 0.1), beside(li, p.a, side, 0.1)])
		else:
			pts = [beside(li, p.a, side, 0.1), beside(li, p.b, side, 0.1)]
			var back := _back(li, side, p.a, p.b, float(deep))
			back.reverse()
			pts.append_array(back)
		if pts.size() >= 3 and not Geometry2D.triangulate_polygon(PackedVector2Array(pts)).is_empty():
			return pts
	return []


## The back of a shape from `a` to `b`: its ends, and what is needed in between to follow the lane.
func _back(li: int, side: float, a: float, b: float, deep: float) -> Array:
	var all := []
	var n := maxi(1, int(ceil((b - a) / float(cfg.back_every))))
	for k in n + 1:
		var s := lerpf(a, b, float(k) / float(n))
		var q := beside(li, s, side, deep)
		if float(f.plots.nearest(q).dist) < f.plots.half_w + deep - 0.5:   # inside a bend: another part of the lane is nearer
			continue
		if not all.is_empty() and (all[-1] as Vector2).distance_to(q) < float(cfg.back_every) * 0.6:
			all[-1] = ((all[-1] as Vector2) + q) * 0.5             # (and there the backs of both arms come together in one corner)
			continue
		all.append(q)
	if all.size() < 2:
		return all
	return _fewer(all, float(cfg.back_off))


## A line of points without those that lie on the way anyway.
func _fewer(pts: Array, off: float) -> Array:
	if pts.size() <= 2:
		return pts
	var worst := 0.0
	var at := 0
	for i in range(1, pts.size() - 1):
		var d := Geometry2D.get_closest_point_to_segment(pts[i], pts[0], pts[-1]).distance_to(pts[i])
		if d > worst:
			worst = d
			at = i
	if worst <= off:
		return [pts[0], pts[-1]]
	var left := _fewer(pts.slice(0, at + 1), off)
	left.pop_back()
	return left + _fewer(pts.slice(at), off)


# ---------------------------------------------------------------- at the end of the game

## Does every house he approved stand where it was planned, and on ground of its own, and are there no others? "" or what is wrong.
func stand() -> String:
	var now := {}
	for h in f.plots.houses:
		if h.kind != "annex":
			now[f.house_id(h)] = h.poly
			if not approved.has(f.house_id(h)):
				return "the house at %s was never drawn" % _near(h.poly)
	var ids: Array = approved.keys()
	for i in ids.size():
		var p: Array = approved[ids[i]]
		var it := "the house approved at %s" % _near(p)
		if not Play.fixed.has(ids[i]):
			return it + " is gone"
		if not _same(p, Play.fixed[ids[i]].poly) or not _same(p, now.get(ids[i], p)):
			return it + " has moved"
		for j in range(i + 1, ids.size()):
			var shared := 0.0
			for x in Geometry2D.intersect_polygons(PackedVector2Array(p), PackedVector2Array(approved[ids[j]])):
				shared += absf(PlotDraw._area(x))
			if shared > float(cfg.shared_most):
				return "%s and the one at %s stand on the same ground (%.1f m2 of it)" % [it, _near(approved[ids[j]]), shared]
	return ""


func _same(p: Array, q: Array) -> bool:
	if p.size() != q.size():
		return false
	for i in p.size():
		if (p[i] as Vector2).distance_to(q[i]) > 0.01:
			return false
	return true


## Where every house he approved stands, in one word: the same places give the same word.
func places() -> String:
	var out := []
	for id in approved:
		out.append((approved[id] as Array).map(func(q): return [roundi(q.x * 100.0), roundi(q.y * 100.0)]))
	return JSON.stringify(out).md5_text()


# ---------------------------------------------------------------- the clicks

## One shape: clicked, ticked, and its houses approved.
func _shape(tid: int, part: Dictionary) -> void:
	var spots: Array = part.spots
	var before := PlotDraw.zones.keys()
	var why := ""
	for look in cfg.look_from:                                # a click that did not reach the ground (something of the game's panels lay over it): he looks from another height and starts again
		why = await _click_round(spots, float(look))
		if why == "":
			break
		await _clear_tool()
	if why != "":
		broke = why
		return
	shapes += 1
	if shapes % 2 == 1:                                       # the tick: Enter and the round button in turn
		await m.play("play_test")._in_key(KEY_ENTER)
	else:
		await _press("Zone_tick")
		if broke != "":
			return
	await _frames(3)
	var made := PlotDraw.zones.keys().filter(func(z): return not before.has(z))
	if not PlotDraw.drawing.is_empty() or made.is_empty():
		if PlotDraw.drawing.size() == spots.size() and str(f.note) == PlotDraw.say("no_ground"):
			await _nothing(spots, str(f.note))                      # (all of it was taken: his mistake, not the game's)
			return
		broke = "the tick (%s) did not finish the shape of %d points at %s; the game says '%s'" % ["Enter" if shapes % 2 == 1 else "the round button", spots.size(), _near(spots), str(f.note)]
		return
	var planned := []
	var outline := {}
	var no_lane := 0
	for z in made:
		for pid in PlotDraw.zones[z].houses:
			planned.append(str(pid))
			outline[str(pid)] = (PlotDraw.zones[z].houses[pid].poly as Array).duplicate()
			no_lane += int(not f.zd_reached(PlotDraw.zones[z].houses[pid]))
	if planned.is_empty():
		await _nothing(spots, str(f.note))
		return
	var was := room(tid)
	await _press("Zone_hammer_all")                           # the big hammer beside the shape
	if broke != "":
		return
	var got := 0
	for pid in planned:
		if Play.fixed.has(pid):
			got += 1
			approved[pid] = outline[pid]
	if got < planned.size() - no_lane:
		broke = "the hammer approved %d of the %d houses planned at %s; the game says '%s'" % [got, planned.size(), _near(spots), str(f.note)]
		return
	if got == 0:                                              # every one of them turned away from the lane it was drawn along
		await _nothing(spots, str(f.note))
		return
	homes += got
	_empty_run = 0
	if room(tid) <= was and int(Play.waiting_by.get(tid, 0)) <= 0:
		broke = "%d houses were approved at %s, but %s has no more free places than before (%d)" % [got, _near(spots), str(Towns.book(tid).name), was]
		return
	if not PlotDraw.zones.is_empty():                         # houses no lane reaches: away with them
		await _press("Zone_bin_all")


## A shape in which no house fits: the bin takes it away, and he does not draw there again. That the ground is too far from water is an honest
## answer. "No room" or "too steep", time after time, on free ground beside a lane that is not steep, is not; nor is any answer before the
## first house.
func _nothing(spots: Array, words: String) -> void:
	empty += 1
	said = words
	_tried.append(PackedVector2Array(spots))
	if homes == 0 or not words.contains(PlotDraw.say("no_water")):
		_empty_run += 1
	if _empty_run >= int(cfg.empty_most):
		broke = "%d shapes one after another on free ground beside a lane, the last at %s, and no house in any of them; the game says '%s'" % [_empty_run, _near(spots), words]
		return
	if not PlotDraw.zones.is_empty() and PlotDraw.picked >= 0:
		await _press("Zone_bin_all")
	if not PlotDraw.zones.is_empty() or not PlotDraw.drawing.is_empty():
		await _clear_tool()


## The Plots tool in hand, the ground under the camera, and a click on every spot. "" or what went wrong.
func _click_round(spots: Array, dist: float) -> String:
	await _clear_tool()
	if f.tool != "zone":
		await m.play("play_test")._wl_tool("zone")
	if f.tool != "zone":
		return "the Plots button does not take the Plots tool (the tool in hand is '%s')" % f.tool
	var mid := Vector2.ZERO
	for q in spots:
		mid += q / float(spots.size())
	await m.play("play_test")._in_look(mid, dist)
	for q in spots:
		var had := PlotDraw.drawing.size()
		clicks += 1
		await m.play("play_test")._in_click(m.play("play_test")._in_at(q), MOUSE_BUTTON_LEFT, had >= 3)      # (Shift from the fourth on: without it the fourth click finishes the shape, and here the tick is pressed)
		if PlotDraw.drawing.size() != had + 1:
			var over: Control = f.get_viewport().gui_get_hovered_control()
			return "a click with the Plots tool on the ground at (%.1f, %.1f) put no point there (point %d of %d; under the mouse: %s)" % [q.x, q.y, had + 1, spots.size(), str(over.name) if over != null else "nothing of the game's panels"]
	return ""


## K7, step 4: a terrace wall from one spot to another, planted with `crop`: the Terraces tool in hand, the crop's button, a click where it begins
## and a click where it ends. "" or what the tool did not do.
func wall(from: Vector2, to: Vector2, crop: String) -> String:
	var play = m.play("play_test")
	var cam = m.cam
	var view := {"target": cam.target, "yaw": rad_to_deg(cam.yaw), "pitch": rad_to_deg(cam.pitch), "dist": cam.dist, "fov": cam.fov}
	var why := ""
	var n := Terraces.walls.size()
	for look in cfg.look_from:
		why = ""
		await play._wl_tool("terrace")
		if f.tool != "terrace":
			why = "the Terraces button does not take the Terraces tool (the tool in hand is '%s')" % f.tool
			break
		var button := "Terrace_" + str(Terraces.crop_of(crop).name)
		if not await play._in_press(button) or f.terraces().crop != crop:
			why = "the button '%s' does not choose what to plant" % button
			break
		await play._in_look((from + to) * 0.5, float(look))
		for q in [from, to]:
			clicks += 1
			await play._in_click(play._in_at(q))
		clicks += 1                                            # (TH1: it is a plan now; the hammer over it builds it)
		await play._in_press("Terrace_build")
		if Terraces.walls.size() > n:
			break
		why = "two clicks with the Terraces tool and the hammer, at %s and (%.0f, %.0f), built no wall; the game says '%s'" % [_near([from]), to.x, to.y, f.terraces().said if f.terraces().said != "" else str(f.note)]
		await play._in_key(KEY_ESCAPE)                         # (what is begun is given up, and he looks from another height)
	for k in 2:
		if f.tool == "terrace":
			await play._in_key(KEY_ESCAPE)
	if why == "" and f.tool == "terrace":
		why = "Esc does not put the Terraces tool away"
	cam.set_view(view)
	if why != "":
		broke = why
	else:
		walls += 1
	return why


## Nothing being drawn and no shape picked: Esc, as often as it takes.
func _clear_tool() -> void:
	for k in 3:
		if f.tool != "zone" or (PlotDraw.drawing.is_empty() and PlotDraw.picked < 0):
			return
		await m.play("play_test")._in_key(KEY_ESCAPE)


## Done drawing: Esc until the tool is put away.
func _put_away() -> void:
	await _clear_tool()
	if f.tool == "zone":
		await m.play("play_test")._in_key(KEY_ESCAPE)
	if f.tool == "zone":
		broke = "Esc does not put the Plots tool away"


## One of the tool's round buttons, by a real click, once it is there and takes clicks (beside a shape being drawn it waits a moment).
func _press(name: String) -> void:
	var b: Button = null
	for k in int(cfg.button_frames):
		b = f.game_ui.find_child(name, true, false) as Button
		if b != null and b.is_visible_in_tree() and b.mouse_filter == Control.MOUSE_FILTER_STOP and not b.disabled:
			break
		b = null
		await _frames(1)
	if b == null or not await m.play("play_test")._in_press(name):
		broke = "the Plots tool's round button '%s' is not on the screen, or takes no clicks" % name


func _frames(n: int) -> void:
	for i in n:
		await f.get_tree().process_frame


func _near(spots: Array) -> String:
	return "(%.0f, %.0f)" % [(spots[0] as Vector2).x, (spots[0] as Vector2).y]
