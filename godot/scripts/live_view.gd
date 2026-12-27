class_name LiveView
extends Node3D
## Live goods plan L5 (v1.226): see the live fish happen. While fish is shown on the map (and live fish is on), every
## load on its way is a plain block (the carrier) with the fish picture and its number on a badge just above it,
## moving along the lane with it; someone walking back empty has none. A shopper walking a fish home shows its badge
## only when the camera is close or the mouse is on it, so dozens of them do not hide the big loads. Badges that
## would sit on one another going the same way are joined into one with the sum. LiveFish has the rules; this only
## draws what it says. Numbers in data/live_view.json.

var field: PlotField
var _nodes := {}                       # load id -> {"root", "label", "box"}
var _late := 0                         # O4: microseconds spent on new ways in this picture
var _paths_were := {}                  # O4: the ways as they were before lanes or buildings changed, for those whose turn has not come yet
var _ways_were := {}
var _paths := {}                       # "from>to" -> PackedVector2Array along the lanes
var cfg := {}
var shown := 0                         # badges on screen last frame (for tests)
var last := []                         # [{at, n, who}] drawn last frame (for tests)
var boats := []                        # v1.280: [{id, at, n}] the catch aboard each fishing boat, drawn last frame
var picks := []                        # v1.281: [{id, at, n}] what each picker has, drawn last frame


func _ready() -> void:
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/live_view.json"))


## Where a place key of LiveFish stands on the map.
func spot_of(key: String, T: Dictionary):
	var kind := key.get_slice(":", 0)
	var rest := key.substr(kind.length() + 1)
	match kind:
		"store", "stall":
			var i := int(rest)
			return field.services[i].at if i >= 0 and i < field.services.size() else null
		"land":
			if rest.contains(Angling.MARK):                       # N1
				return Angling.stands(T, rest)
			for L in T.get("plan", {}).get("landings", []):
				if str(L.house) == rest:
					return L.at
		"home":
			var hid := rest.get_slice("/", 0)
			for h in field.plots.houses:
				if str(h.get("kind", "")) != "annex" and field.house_id(h) == hid:
					return h.m
	return null


## Where a load is now and how far along: {"at": Vector2, "y"} or {} when it cannot be placed.
## can_wait (O4): one whose way nobody has walked yet may be left out of this picture ({}) when a good part of it has gone into new ways already: at dawn
## thirty set off at once, and the game stood still for over half a second.
func where_load(ld: Dictionary, T: Dictionary, hour: float, can_wait := false) -> Dictionary:
	var a = spot_of(str(ld.from), T)
	var b = spot_of(str(ld.to), T)
	if a == null or b == null:
		return {}
	var key := "%s>%s" % [str((a as Vector2).round()), str((b as Vector2).round())]
	var foot := not str(ld.who) in ["mule", "cart"]
	var late := false                                          # (O4)
	if RealCarry.on and not _paths_were.is_empty() and not (_paths.has(key) and _ways.has(key if foot else key + "#")):
		late = _late > int(float(cfg.ways_ms) * 1000.0) and _paths_were.has(key) and _ways_were.has(key if foot else key + "#")
	if can_wait and not late and _late > int(float(cfg.ways_new_ms) * 1000.0) and not (_paths.has(key) and (not RealCarry.on or _ways.has(key if foot else key + "#"))):
		return {}
	var _t := Time.get_ticks_usec()
	if not late and not _paths.has(key):
		_paths[key] = field.seen_way(a, b)
	var p: PackedVector2Array = _paths_were[key] if late else _paths[key]
	var leg := maxf(0.0001, float(ld.arrive) - float(ld.left))
	var u := clampf((hour - float(ld.left)) / leg, 0.0, 1.0)
	if str(ld.who) == "shopper" and str(ld.get("leg", "out")) == "out":
		u = clampf((hour - float(ld.left)) / leg, 0.0, 1.0)
	if NewTime.on:                                             # T1: an even pace in real time, by day and by night
		u = NewTime.frac(float(ld.left), float(ld.arrive), hour)
	if RealCarry.on and p.size() >= 2:                        # RC3: where on the way, which way it faces and how far it has walked, for the figure
		var W: Dictionary = _ways_were[key if foot else key + "#"] if late else _way(key, p, foot)
		_late += Time.get_ticks_usec() - _t
		if str(ld.who) in ["person", "child"] and _at_a_deck(str(ld.from) if str(ld.from).begins_with("land:") else str(ld.to)):   # Y8: he sets off slowly from the boat, and comes to a stop beside it
			var far := float(W.len)
			var joins := minf(float(Berthing.cfg.fade.joins), far * 0.5)
			u = StepAshore.sets_off(u * far, joins) / far if str(ld.from).begins_with("land:") else 1.0 - StepAshore.sets_off((1.0 - u) * far, joins) / far
		if str(ld.who) == "child":                             # a child walks a little behind its adult
			u = maxf(0.0, u - float(cfg.get("child_behind_m", 0.9)) / maxf(1.0, float(W.len)))
		var w := Movers.where(W, u)
		if W.has("room"):
			w["room"] = W.room
		return {"at": w.at, "w": w}
	var at: Vector2 = BoatRoutes.along(p, u).at if p.size() >= 2 else (a as Vector2).lerp(b, u)
	return {"at": at}


var _marks: MultiMeshInstance3D = null
var _marks_t := 0.0
var marks_shown := 0                   # T2: houses marked last time (for tests)


## T2: over each house whose family ate its spare at sunrise, a yellow mark; over a hungry one, a red mark. One
## MultiMesh for the lot, drawn again twice a second.
func _larder_marks(delta: float) -> void:
	if RealCarry.on:                                         # RC5: no marks for food in a larder (the house card still tells it)
		if _marks != null:
			_marks.multimesh.instance_count = 0
		return
	_marks_t -= delta
	if _marks_t > 0.0:
		return
	_marks_t = 0.5
	if _marks == null:
		_marks = MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var sm := SphereMesh.new()
		sm.radius = 0.4
		sm.height = 0.8
		sm.radial_segments = 12
		sm.rings = 6
		mm.mesh = sm
		_marks.multimesh = mm
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		_marks.material_override = mat
		add_child(_marks)
	var spots := []
	if NewTime.on and LiveFish.on():
		for h in field.plots.houses:
			if str(h.get("kind", "")) == "annex":
				continue
			var T: Dictionary = LiveFish.towns.get(int(h.get("town", 0)), {})
			if T.is_empty():
				continue
			var hid: String = field.house_id(h)
			var col := Color(0, 0, 0, 0)
			for f in int(h.get("families", 1)):
				var fk := "%s/%d" % [hid, f]
				if (T.get("hungry", {}) as Dictionary).has(fk):
					col = Color(0.92, 0.18, 0.12)
				elif (T.get("spare", {}) as Dictionary).has(fk) and col.a == 0.0:
					col = Color(0.98, 0.82, 0.15)
			if col.a > 0.0:
				var m: Vector2 = h.m
				var y := PlotField.height(m.x, m.y) + float(h.get("floor_y", 0.0)) * 0.0 + float(h.get("floors", 1)) * 3.0 + 3.5
				spots.append([Vector3(m.x, y, m.y), col])
	var mmm := _marks.multimesh
	mmm.instance_count = spots.size()
	for i in spots.size():
		mmm.set_instance_transform(i, Transform3D(Basis.IDENTITY, spots[i][0]))
		mmm.set_instance_color(i, spots[i][1])
	marks_shown = spots.size()


func _process(_delta: float) -> void:
	var _fz := Time.get_ticks_usec()                         # O4: a named part of the freeze log
	_follow(_delta)
	FreezeLog.part("the fish and food carriers", _fz)


func _follow(_delta: float) -> void:
	_larder_marks(_delta)
	var live_good := LiveFish.on() and (Track.good == "fish" or (NewTime.on and NewTime.foods().has(Track.good)))   # T5: every live food
	var want := Track.on() and (live_good or Gather.has(Track.good) or BuildingWorks.loads.any(func(l): return str(l.good) == Track.good))
	var always := RealCarry.on and LiveFish.on()  # RC3: the carriers are always seen; numbers only while fish is shown
	if always:
		live_good = true
	want = want or always
	if not always and field.movers != null and not field.movers.guests.is_empty():
		field.movers.guests = []
	_late = 0
	if _sig_ways != str(field._live_sig):                      # lanes or buildings changed: the ways are found again
		_sig_ways = str(field._live_sig)
		if _ways_were.size() > 800:
			_ways_were = {}
			_paths_were = {}
		_ways_were = _ways.merged(_ways_were) if RealCarry.on else {}   # O4: a few in each picture; until its own turn comes a carrier goes on along the way he was on
		_paths_were = _paths.merged(_paths_were) if RealCarry.on else {}
		_ways = {}
		if RealCarry.on:
			_paths = {}
	var numbers := Track.on() and (Track.shows("fish") or (NewTime.on and NewTime.foods().any(func(g): return Track.shows(str(g)))))
	if not want:
		if not _nodes.is_empty():
			for k in _nodes:
				_nodes[k].root.queue_free()
			_nodes = {}
		if _blocks != null:
			_blocks.multimesh.instance_count = 0
		shown = 0
		last = []
		boats = []
		picks = []
		return
	if _seen_version != Track.version:                         # another good is shown: the badges' pictures are made again
		_seen_version = Track.version
		for k in _nodes:
			_nodes[k].root.queue_free()
		_nodes = {}
	carriers = []
	var _fn := FreezeLog.now()
	var hour := field.live_hour()
	var cam := get_viewport().get_camera_3d()
	var seen := {}
	var items := []
	for tid in LiveFish.towns:
		var T: Dictionary = LiveFish.towns[tid]
		for ld in (T.get("loads", []) if live_good else []):
			var n := int(ld.get("n", 0))
			if RealCarry.on:                                    # RC3: every carrier is seen; the number is of the good shown on the map
				n = 0
				for b in ld.get("items", []):
					if numbers and Track.shows(LiveFish.food_of(b)):
						n += int(b[0])
			elif NewTime.on:                                    # T5: only the crates of the food shown
				n = 0
				var mine := str(ld.get("good", "")) == Track.good
				for b in ld.get("items", []):
					if LiveFish.food_of(b) == Track.good:
						n += int(b[0])
						mine = true
				if not mine:
					continue
			if str(ld.who) == "shopper" and (str(ld.get("leg", "out")) == "out" or RealCarry.on):
				n = 0                                           # walking to the stall empty-handed (RC5: or home: tracking stops at the point of sale)
			var w := where_load(ld, T, hour, true)
			if w.is_empty():
				continue
			var itm := {"id": str(tid) + ":" + str(ld.id), "at": w.at, "n": n, "who": str(ld.who), "to": str(ld.to), "carrier": str(ld.get("carrier", ld.id))}
			if w.has("w"):
				itm["w"] = w.w
				itm["trip"] = [float(ld.left), float(ld.arrive), false]
				carriers.append({"tid": tid, "carrier": str(itm.carrier), "ld": ld, "back": false, "at": Vector3(w.at.x, float(w.w.y), w.at.y)})
			for b in ld.get("items", []):                       # v1.339: all it carries, whatever the map shows: seen in the cart (E2: or in its hands)
				itm["load_n"] = int(itm.get("load_n", 0)) + int(b[0])
				itm["load"] = LiveFish.food_of(b)
			items.append(itm)
	_fn = FreezeLog.fine("carriers: out", _fn)
	if RealCarry.on:                                          # RC3: carriers walking back empty-handed: a block, no number
		for tid in LiveFish.towns:
			var TR: Dictionary = LiveFish.towns[tid]
			for r in TR.get("returns", []):
				var wr := where_load(r, TR, hour, true)
				if not wr.is_empty() and float(r.left) <= hour and float(r.arrive) > hour:   # (H1: back already: the rules take it off their list only when something else happens)
					if wr.has("w"):
						carriers.append({"tid": tid, "carrier": str(r.carrier), "ld": r, "back": true, "at": Vector3(wr.at.x, float(wr.w.y), wr.at.y)})
					items.append({"trip": [float(r.left), float(r.arrive), true], "w": wr.get("w"), "carrier": str(r.carrier), "id": "r%s:%s:%s" % [str(tid), str(r.carrier), str(r.left)], "at": wr.at, "n": 0, "who": str(r.who), "to": str(r.to)})
		for q in field.angling().walking(hour):                 # N1: who goes to the shore with a rod, and home again
			var wa := where_load(q[1], q[0], hour)
			if wa.has("w"):
				items.append({"trip": [float(q[1].left), float(q[1].arrive), false], "w": wa.w, "carrier": str(q[1].carrier), "id": "%s:%s" % [str(q[1].id), str(q[1].carrier)], "at": wa.at, "n": 0, "who": "person", "to": str(q[1].to)})
	_fn = FreezeLog.fine("carriers: back", _fn)
	for ld in BuildingWorks.loads:                            # U2: building goods on their way to a house being made bigger
		if str(ld.good) != Track.good:
			continue
		var hb = spot_of("home:" + str(ld.house) + "/0", {})
		if hb == null:
			continue
		var from: Vector2 = field.works_spot(int(ld.town))
		var key := "%s>%s" % [str(from.round()), str((hb as Vector2).round())]
		if not _paths.has(key):
			_paths[key] = field.track_way(from, hb)
		var p: PackedVector2Array = _paths[key]
		var u := clampf((BuildingWorks.clock - float(ld.left)) / maxf(0.0001, float(ld.arrive) - float(ld.left)), 0.0, 1.0)
		items.append({"id": "w:" + str(ld.id), "at": BuildingWorks.along_or(p, from, hb, u), "n": int(ld.n), "who": str(ld.who), "to": "home:" + str(ld.house)})
	var joined := []                                          # loads close together going the same way: one badge, the sum
	for it in items:
		var put := false
		for j in joined:
			if str(j.to) == str(it.to) and (j.at as Vector2).distance_to(it.at) < float(cfg.join_m) and str(j.who) != "shopper" and str(it.who) != "shopper":
				j.n = int(j.n) + int(it.n)
				j.ids.append(it.id)
				put = true
				break
		if not put:
			var c: Dictionary = it.duplicate()
			c["ids"] = [it.id]
			joined.append(c)
	_fn = FreezeLog.fine("carriers: building goods", _fn)
	shown = 0
	last = []
	if RealCarry.on and field.movers != null:                 # RC3: walking figures; a plain block only for what has no figure's way
		field.movers.guests = _guests(items)
		_draw_blocks(items.filter(func(x): return x.get("w") == null))
	else:
		_draw_blocks(items)                                     # T section: every carrier's block in one MultiMesh
	_fn = FreezeLog.fine("carriers: figures", _fn)
	if RealCarry.on and numbers:                              # RC3: the fish waiting at a landing has its own number
		for tid in LiveFish.towns:
			var TL: Dictionary = LiveFish.towns[tid]
			for L in TL.get("plan", {}).get("landings", []):
				var nl := 0
				for b in TL.get("places", {}).get("land:" + str(L.house), []):
					nl += int(b[0]) if Track.shows(LiveFish.food_of(b)) else 0
				if nl > 0:
					joined.append({"ids": ["land%s:%s" % [str(tid), str(L.house)]], "at": L.at, "n": nl, "who": "landing", "to": ""})
	var max_b := int(cfg.get("max_badges", 40))
	for it in joined:
		var k := str(it.ids[0])
		var at: Vector2 = it.at
		var y := maxf(0.0, PlotField.height(at.x, at.y))
		var pos := Vector3(at.x, y, at.y)
		var show_badge := int(it.n) > 0 and shown < max_b and (numbers or not str(it.ids[0]).contains(":") or str(it.ids[0]).begins_with("w:"))
		if show_badge and str(it.who) == "shopper" and cam != null:   # a shopper's badge only when close or under the mouse
			var close := cam.global_position.distance_to(pos) < float(cfg.shopper_close_m)
			var under := get_viewport().get_mouse_position().distance_to(cam.unproject_position(pos)) < float(cfg.hover_px)
			show_badge = close or under
		if show_badge:                                       # a badge only where a number shows (a node each, joined loads share one)
			seen[k] = true
			var node: Dictionary = _nodes.get(k, {})
			if node.is_empty():
				node = _make(str(it.who))
				_nodes[k] = node
			node.root.position = pos
			node.label.text = str(int(it.n))
			shown += 1
		last.append({"at": at, "n": int(it.n), "who": str(it.who), "badge": show_badge})
	boats = [] if (not numbers if RealCarry.on else not live_good) else (field.boats_catch(Track.good) if not RealCarry.on else [])
	if RealCarry.on and numbers:                              # K3: every catch that is shown: fish, tuna, anchovies
		for g in Track.shown():
			if NewTime.foods().has(str(g)):
				boats.append_array(field.boats_catch(str(g)))
	# v1.280: the catch aboard each fishing boat, going up as it fishes
	picks = []
	_fn = FreezeLog.fine("carriers: catch", _fn)
	for rn in field.runs_now():                               # RC5: the other goods' carriers can be clicked too
		carriers.append({"tid": -1, "carrier": str(rn.id), "ld": rn, "back": false, "at": rn.at3, "run": rn})
	for g in Track.shown():
		picks.append_array(field.gather_now(str(g)))
		picks.append_array(field.runs_now(str(g)))            # RC5: and the acted-out store runs of the goods still on the daily sum
	_fn = FreezeLog.fine("carriers: runs", _fn)
	for b in boats + picks:
		var bk := str(b.id)
		seen[bk] = true
		var bnode: Dictionary = _nodes.get(bk, {})
		if bnode.is_empty():
			bnode = _make("pick" if bool(b.get("land", false)) else "boat")
			_nodes[bk] = bnode
		var by := maxf(0.0, PlotField.height((b.at as Vector2).x, (b.at as Vector2).y)) if bool(b.get("land", false)) else 0.0
		bnode.root.position = Vector3((b.at as Vector2).x, by, (b.at as Vector2).y)
		var bt := str(int(b.n))
		if bnode.label.text != bt:
			bnode.label.text = bt
	field._carrier_card()
	for k in _nodes.keys():
		if not seen.has(k):
			_nodes[k].root.queue_free()
			_nodes.erase(k)


func _make(who: String) -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	var box: MeshInstance3D = null                            # the carrier's block is drawn in the one MultiMesh (_draw_blocks)
	var badge := Node3D.new()                                 # the same badge as the marks: the picture on a pale tile, the number on a dark box
	badge.position = Vector3(0, float(cfg.badge_above), 0)
	root.add_child(badge)
	var C: Dictionary = Track.cfg
	var B: Dictionary = C.badge
	var unit := float(C.unit)
	var tile := float(B.tile)
	var bh := float(B.box_h)
	var bw := float(B.pad) * 2.0 + float(B.digit) * 2.0
	var wide := tile + float(B.gap) + bw
	var tile_x := -wide * 0.5 + tile * 0.5 + float(cfg.badge_beside)
	var box_x := wide * 0.5 - bw * 0.5 + float(cfg.badge_beside)
	badge.add_child(_sprite(TrackView._rounded(int(tile), int(tile), int(B.radius), _col(C.colours.tile), _col(C.colours.tile_rim)), unit, Vector2(tile_x, 0), 6))
	var pic := GameUI.icon(Track.icon_of(Track.good if (NewTime.on or who == "pick") else "fish"))
	if pic != null:
		badge.add_child(_sprite(pic, unit * (tile - float(B.inset) * 2.0) / float(pic.get_width()), Vector2(tile_x, 0), 7))
	badge.add_child(_sprite(TrackView._rounded(int(bw), int(bh), int(B.radius), _col(C.colours.box), _col(C.colours.box)), unit, Vector2(box_x, 0), 7))
	var lb := Label3D.new()
	lb.font = TrackView._bold()
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.fixed_size = true
	lb.no_depth_test = true
	lb.render_priority = 9
	lb.pixel_size = unit
	lb.font_size = int(B.font)
	lb.outline_size = 0
	lb.modulate = _col(C.colours.number)
	lb.offset = Vector2(box_x, 0)
	badge.add_child(lb)
	return {"root": root, "badge": badge, "label": lb, "box": box}


var _seen_version := -1
var carriers := []                     # RC5: the carriers out now, for a click: [{"tid", "carrier", "ld", "back", "at": Vector3}]


## RC5: the carrier under the mouse (its figure, or the number riding over it), or {}.
func carrier_under(pos: Vector2, cam: Camera3D) -> Dictionary:
	var best := {}
	var bd := float(RealCarry.cfg.card.click_px)
	for c in carriers:
		var p: Vector3 = c.at
		if cam == null or cam.is_position_behind(p):
			continue
		var feet := cam.unproject_position(p)
		var head := cam.unproject_position(p + Vector3(0, 1.8, 0))
		var d := Geometry2D.get_closest_point_to_segment(pos, feet, head).distance_to(pos)
		if d < bd and field.house_between(p + Vector3(0, 0.9, 0)):   # hidden behind a house: only its number, which shows over the roof, can be clicked
			d = INF
		if Track.good != "":
			var up := cam.unproject_position(p + Vector3(0, float(cfg.badge_above), 0)) - pos
			up.y -= field.track_view.number_up(str(c.run.id) if c.has("run") else "%s:%s" % [str(c.tid), str(c.ld.get("id", ""))])   # X4: where it has made room for another
			if absf(up.y) < bd and absf(up.x) < bd * 2.2:
				d = minf(d, bd * 0.9)
		if d < bd:
			bd = d
			best = c
	return best


## The carrier of this town with this name, if it is out now (it keeps its name there and back).
func carrier_named(tid: int, who: String) -> Dictionary:
	for c in carriers:
		if int(c.tid) == tid and str(c.carrier) == who:
			return c
	return {}


var _sig_ways := ""
var _ways := {}                        # RC3: the ways as Movers.where reads them: {"path", "cum", "ys", "len", speed so that u = 0 to 1}
func _way(key0: String, p: PackedVector2Array, foot := true) -> Dictionary:
	var key := key0 if foot else key0 + "#"                       # (X2: mules and carts stay off the steps at the doors)
	if not _ways.has(key):
		var f := Movers._fine(p)
		var cum := PackedFloat32Array([0.0])
		for i in range(1, f.size()):
			cum.append(cum[i - 1] + f[i].distance_to(f[i - 1]))
		if field.movers != null and not field.door_steps.list.is_empty():   # X2: round the steps at the doors on the way, and up those at his own
			var b: Dictionary = field.door_steps.walked(f, cum, 0.3 if foot else 0.75, foot)
			if not b.is_empty():
				f = b.path
				cum = b.cum
		var w := Stands.walked(f, field._stands_at)                # N26: in by the steps or the level way of a building's terrace
		if not w.is_empty():
			f = w.path
			cum = w.cum
		var ln := maxf(0.5, cum[cum.size() - 1])
		_ways[key] = {"path": f, "cum": cum, "len": ln, "speed": ln, "start": 0.0, "stay": 0.0}
		_ways[key].merge(field.walk_heights(f, cum))             # "ys" and "treads" (G1)
		if StoneRun.on("walk") and field.movers != null and not field.movers.walls_now.is_empty():
			_ways[key]["room"] = field.movers._room(f, 0.32, field.movers.walls_now)
	return _ways[key]


## P2 (27 Dec 2026): the way of one of a boat's two, in the morning, from the door of his house down to where he takes hold of the boat (BeachHaulShow draws him on it): the way
## on which their fish goes, the other way round, and the last metres past the bow, the man on the one side and the child on the other. {} = there is none.
func to_the_boat(hid: String, H: BeachHaulShow, boy: bool) -> Dictionary:
	var key := "boat>%s>%s>%s" % [hid, str(H.at.round()), boy]
	if _ways.has(key):
		return _ways[key]
	var a = spot_of("home:" + hid, {})
	if a == null:
		return {}
	var b := H.land
	for T in LiveFish.towns.values():
		for L in T.get("plan", {}).get("landings", []):
			if str(L.house).get_slice("#", 0) == hid and str(L.get("park", "")) != "shore":
				b = L.at
	var p := field.track_way(b, a).duplicate()
	p.reverse()
	var C: Dictionary = BeachHaul.cfg.morning
	while p.size() > 1:                                       # as far as the boat, but not beside it
		var o := H.own(p[-1])
		if o.length() > float(C.leaves_way) and (o.length() > float(C.from_the_side) or o.y > float(C.behind_bow)):
			break
		p.remove_at(p.size() - 1)
	var side := -1.0 if boy else 1.0
	for q in C.past_bow:
		p.append(H.on_map(Vector2(float(q[0]) * side, float(q[1]))))
	p.append(H.holds(boy))
	return _way(key, p)


## RC3: each live carrier as one of the game's walking figures (MoversView draws them). A family's child keeps to its
## adult's side of the lane, a step behind; who a carrier is stays the same from day to day.
func _guests(items: Array) -> Array:
	var out := []
	for it in items:
		if not it.has("w"):
			continue
		var who := str(it.who)
		var kind := who if who in ["mule", "cart", "child"] else "people"
		var fam := str(it.get("carrier", it.id)).get_slice(":", 1)
		var rf := absf(float(hash(fam) % 1000)) / 1000.0         # the family: which side of the lane
		var rc := absf(float(hash(str(it.get("carrier", it.id))) % 1000)) / 1000.0
		var own := _of_the_boat(kind, str(it.get("carrier", "")), it.get("trip", []))   # H1
		out.append({"kind": kind, "w": it.w, "aside": 0.0 if kind == "cart" else lerpf(0.2, 0.7, rf), "look": Color(rc, fposmod(rc * 7.3, 1.0), fposmod(rc * 13.7, 1.0), 0.0),
			"who": "woman" if rc < 0.4 else "man", "tall": float(cfg.get("child_tall", 0.66)) if kind == "child" else (lerpf(0.95, 1.04, rc) if kind == "people" else 1.0), "step": rc,
			"good": str(it.get("load", "")), "n": int(it.get("load_n", 0))})
		out[-1].merge(own, true)
		if own.has("crew"):
			_comes_ashore(out[-1], it)
			_from_the_boat(out[-1], not bool(it.trip[2]) and float(it.w.get("walked", INF)) < float(BeachHaul.cfg.get("times", {}).get("joins", 0.0)))
	return out


## Y8: does the boat of this landing ("land:<house>") lie at a quay or a pier, with a crew that is drawn?
func _at_a_deck(land: String) -> bool:
	if not StepAshore.on() or not land.begins_with("land:") or land.contains(Angling.MARK) or not FishingDay.on():
		return false
	var c := field.fishing_day().crew(land.trim_prefix("land:"))
	return not c.is_empty() and Berthing.kind(field.moorings().spot(str(c.key))) in ["quay", "pier"]


var _afoot := {}                       # Y8: carrier -> [the frame it was last drawn in, how much of it was there]
## Y8 (26 Dec 2026): one of a boat's crew on foot from a quay or a pier: he fades in where he steps out, and away again when he is back there (and in once more with the next fish, if there is any left). The child stands beside him at first.
func _comes_ashore(g: Dictionary, it: Dictionary) -> void:
	if not _at_a_deck("land:" + str(g.crew)):
		return
	var F: Dictionary = Berthing.cfg.fade
	var key := str(it.carrier)
	var now := Engine.get_process_frames()
	var fast := maxf(0.01, field._step_fast)
	var was: Array = _afoot.get(key, [-9, 1.0])
	if now - int(was[0]) > 2:                                # not there a moment ago: just stepped out, or a game loaded with him under way
		was[1] = 0.0 if (Coin.clock - FishingDay.seconds(float(it.trip[0]))) / fast < 1.0 else 1.0
	var left := INF
	if bool(it.trip[2]):
		left = (FishingDay.seconds(float(it.trip[1])) - Coin.clock) / fast
	var much := StepAshore.ashore(float(was[1]), field._sea_real, left, fast)
	_afoot[key] = [now, much]
	g["seen"] = much
	if g.kind == "child" and not bool(it.trip[2]):
		g.aside = float(g.aside) - float(F.beside) * (1.0 - smoothstep(0.0, float(F.joins), float(g.w.walked)))


## P2 (26 Dec 2026): the two who pulled their boat up set off from where they stood beside it, and come to the middle of their way within a few steps.
## by, goes: they are drawn there still (BeachHaulShow.walk), so far on from how they stood into their walk; the child, who has its own cap and shirt, all the way.
func _from_the_boat(g: Dictionary, starts: bool) -> void:
	for b in field.boats_node.get_children():
		if not b.has_meta("haul") or str(b.get_meta("house", "")) != str(g.crew) or b.is_queued_for_deletion():
			continue
		var H: BeachHaulShow = b.get_meta("haul")
		g["by"] = H
		g["goes"] = 1.0
		if not starts:
			return
		if not H.walks:                                          # (from now on they are drawn here, not at the boat)
			H.walks = true
			H.goes = Engine.get_process_frames()
		var late := float(BeachHaul.cfg.times.apart) if g.kind == "child" else 0.0
		var k := smoothstep(late, float(BeachHaul.cfg.times.joins), float(g.w.walked))
		var from := H.leaves_from(g.kind == "child")
		var at: Vector2 = from.lerp(g.w.at, k)
		if g.kind != "child":                                      # (N13: round the child, who stands a moment longer)
			at = BeachHaul.round_child(at, from, H.leaves_from(true))
		var w: Dictionary = (g.w as Dictionary).duplicate()
		w.y = float(w.y) + H.high(at) - H.high(g.w.at)
		w.at = at
		var turns := smoothstep(0.0, float(BeachHaul.cfg.times.turns), float(g.w.walked))   # and he turns to his way as he takes his first steps, not at once
		var faces := H.leaves_facing(g.kind == "child")
		w.dir = faces.rotated(faces.angle_to(g.w.dir) * turns)
		g["goes"] = turns
		g.w = w
		g.aside = float(g.aside) * k
		return


## H1: a fishing house's own people. The man and the child who carry its fish are the two of its boat, in the same clothes. While that boat
## is out they are at sea: whoever walks for the house then (fish left from yesterday, the shopping) is drawn as another of the family, a
## woman or another child. trip: [the hour this way began, the hour it ends, is it the walk back].
func _of_the_boat(kind: String, carrier: String, trip: Array) -> Dictionary:
	if Angling.is_rod(carrier):                              # N1: the same man on his way as at the water
		return Angling.looks(carrier)
	if trip.is_empty() or not kind in ["people", "child"] or not FishingDay.on():
		return {}
	var fd := field.fishing_day()
	var c := fd.crew(carrier.get_slice(":", 1))
	if c.is_empty():
		return {}
	if not carrier.begins_with("p2:"):                         # (the other adult of each family does the shopping)
		var a := FishingDay.seconds(float(trip[0]))
		var b := FishingDay.seconds(float(trip[1]))
		var whole := [2.0 * a - b, b] if trip[2] else [a, 2.0 * b - a]   # there and back, so that nobody changes on the way
		if fd.who_walks(carrier.get_slice(":", 1), whole[0], whole[1]) == "crew":
			var p: Vector3 = c.child if kind == "child" else c.man
			return {"look": Color(p.x, p.y, p.z, 0.0), "who": "man", "tall": float(FishTrips.cfg().child_tall) if kind == "child" else 1.0, "crew": carrier.get_slice(":", 1)}
	return {"who": "woman"} if kind == "people" and bool(FishTrips.cfg().others) else {}


var _blocks: MultiMeshInstance3D = null

## Every load's carrier as a plain block, all in one MultiMesh (cheap for a slow graphics card).
func _draw_blocks(items: Array) -> void:
	if _blocks == null:
		_blocks = MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var bm := BoxMesh.new()
		bm.size = Vector3.ONE
		mm.mesh = bm
		_blocks.multimesh = mm
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		_blocks.material_override = mat
		add_child(_blocks)
	var mm2 := _blocks.multimesh
	mm2.instance_count = items.size()
	for i in items.size():
		var it: Dictionary = items[i]
		var sz: Array = cfg.blocks.get(str(it.who), cfg.blocks.person)
		var c: Array = cfg.colours.get(str(it.who), cfg.colours.person)
		var at: Vector2 = it.at
		var y := maxf(0.0, PlotField.height(at.x, at.y)) + float(sz[1]) * 0.5
		mm2.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(float(sz[0]), float(sz[1]), float(sz[2]))), Vector3(at.x, y, at.y)))
		mm2.set_instance_color(i, Color(c[0], c[1], c[2]))


func _sprite(tex: Texture2D, px: float, off: Vector2, prio: int) -> Sprite3D:
	var sp := Sprite3D.new()
	sp.texture = tex
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.fixed_size = true
	sp.no_depth_test = true
	sp.render_priority = prio
	sp.pixel_size = px
	sp.offset = off * float(Track.cfg.unit) / px
	return sp


func _col(a: Array) -> Color:
	return Color(a[0], a[1], a[2], a[3] if a.size() > 3 else 1.0)
