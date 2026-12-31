class_name FeastView
extends Node3D
## FEAST1 (29 Dec 2026, Claude's own project; claude/the-feast.md): draws the evening on which lights are set on the water (Feast has the rules). On every other day of the year this node does one comparison a picture
## and holds no mesh, no light and no walker.
##
## The people are Walkers like all others and are drawn with the same meshes (MoversView.more). Of its own it has: one MultiMesh of paper lanterns (on the lines, at the piers, in a hand, on boats and on the water),
## one of the soft shine round them, one of their shine on the water, one mesh of ropes a town, and three real lights without shadow.

var field: PlotField
var btn: Button = null                 # Test tools, Look: every evening is that evening
var sea: Sea = null
var jobs: Array[Callable] = []         # what is still to be worked out
var made_us := 0                       # how long that took, all together (for the report)
var jobs_done := 0
var longest_us := 0
var frame_us := 0                      # the last picture's (for the report)
var _seen := -1                        # the day last looked at
var _today := false
var _sig := 0                          # what the plans were made from
var _asked := false                    # and has it been asked who comes?
var _next := {}                        # town -> the plan being made
var _folk: Array = []                  # [Walker, group, person, hand (Vector3), is it out, posture from (-1: walks), to, how far, the light they follow: its number in _lights, does it move quickly just now, how much of the small lights falls on them]
var _boats: Array = []                 # [boat, foot, from which second, chance]
var _boats_at := -1.0
var _paper: MultiMeshInstance3D = null
var _halo: MultiMeshInstance3D = null
var _shine: MultiMeshInstance3D = null
var _ropes := {}                       # town -> MeshInstance3D
var _lamps: Array[OmniLight3D] = []
var _carry := []                 # those of _folk who carry a lantern
var _lines: Array = []                 # all lanterns of the harbours
var _lights: Array = []                # all lights of the water: [the light, his entry in _folk, height of the water, that height as it is drawn, the plan it is of]
var _on_water: Array = []              # FEAST2: where each of them is in this picture, as Feast.light_at gives it, and out of the way of boats and of each other
var _water_at := -9.0                  # the second for which that was worked out
var _hulls: Array = []                 # what rides the water there: Sea's own entries
var _hulls_at := -9.0
var _lit_line := -9.0
var _turn := 0
var folk: FeastFolk = null             # FEAST2: they while they stand there
var past: FeastPass = null             # and how whoever still works goes round them
var _past_jobs: Array[Callable] = []
var _legs := {}                        # "town:carrier:when he left" -> [how far to the side, metre by metre]
var _list: Array = []                  # LiveView's list of who is under way, as last looked at
var _trips: Array = []
var past_us := 0                       # (for the report: the longest)


func _init(f: PlotField) -> void:
	field = f
	name = "Feast"


## A new game, or another one loaded.
func forget() -> void:
	Feast.forget()
	jobs.clear()
	_next = {}
	_seen = -1
	_sig = 0
	_today = false
	_clear()


func _clear() -> void:
	for n in [_paper, _halo, _shine, folk] + _ropes.values() + _lamps:
		if n != null and is_instance_valid(n):
			(n as Node).queue_free()
	_paper = null
	_halo = null
	_shine = null
	folk = null
	if past != null and field != null and field.movers != null:
		for w: Walker in field.movers._on_trips:               # (they go the same way again tomorrow)
			w.round_out = PackedFloat32Array()
			w.round_back = PackedFloat32Array()
	past = null
	_past_jobs.clear()
	_legs = {}
	_list = []
	_trips = []
	_ropes = {}
	_lamps.clear()
	_folk = []
	_carry = []
	_boats = []
	_boats_at = -1.0
	_lines = []
	_lights = []
	_on_water = []
	_water_at = -9.0
	_hulls = []
	_hulls_at = -9.0
	_lit_line = -9.0
	if field != null and field.movers != null:
		field.movers.more = Callable()


func _process(_delta: float) -> void:
	if Records.today != _seen:
		_seen = Records.today
		say.call_deferred()
		var was := _today
		_today = Feast.is_day(_seen)
		if was and (not _today or not _next.is_empty() or not Feast.plans.is_empty()):   # (the next morning: all of it is gone)
			Feast.plans = {}
			jobs.clear()
			_next = {}
			_clear()
		_sig = 0
		if _today and not was:
			FeastFolk.soon()
	if not _today:
		return
	var t0 := Time.get_ticks_usec()
	_plan()
	_draw()
	frame_us = Time.get_ticks_usec() - t0


# ---------------------------------------------------------------- the button in Test tools

## Adam looks at it on any evening he likes. Put in by light_sliders.gd, below its own two.
func put_button(page: Node, at: int) -> void:
	Feast.ready()
	btn = Button.new()
	btn.name = "FeastButton"
	btn.tooltip_text = str(Feast.cfg.words.tip)
	btn.focus_mode = Control.FOCUS_NONE
	btn.pressed.connect(_pressed)
	btn.visibility_changed.connect(say)                        # (a church may have come since, or another town is looked at)
	page.add_child(btn)
	page.move_child(btn, at)
	say()


func _pressed() -> void:
	Feast.by_button(not bool(Feast.cfg.every_evening))
	if Feast.is_day(Records.today) != _today:                  # (if it is that evening anyway, nothing is made anew)
		_seen = -1
	say()


func say() -> void:
	if btn != null and is_instance_valid(btn):
		btn.text = " %s " % Feast.button_words(field, Towns.active)


# ---------------------------------------------------------------- working it out

## What the plan hangs on: the town as it stands. (A house more, a pier less: it is made again, and the old one goes on until the new one is ready.)
func _mark() -> int:
	return hash([_seen, field.services.size(), field.plots.houses.size(), int(field._walk.get("walk_key", 0)), Play.homes.size()])


## Where they stand, the lanterns and the ways are worked out when the day begins; who comes only shortly before the bell, for only then it can be told who is out.
func _soon() -> bool:
	return Coin.clock > Feast.bell() + float(Feast.cfg.times.asked)


func _plan() -> void:
	if field._walk.is_empty() or field.live_view == null or field.movers == null or not field._steps.is_empty() or not field._plans_left.is_empty() or not SaveGame.pending.is_empty():
		return                                                 # (the town itself is being worked out)
	if jobs.is_empty():
		if Engine.get_process_frames() % 32 != 0 and _sig != 0 and (_asked or not _soon()):
			return
		var now := _mark()
		if now != _sig:
			_sig = now
			_asked = _soon()
			_next = {}
			for tid in Towns.ids():
				if Feast.may(field, tid):
					_begin(tid)
			jobs.append(_ready_now)
		elif not _asked and _soon():
			_asked = true
			_next = {}
			for tid in Feast.plans:
				_next[tid] = (Feast.plans[tid] as Dictionary).duplicate()
				jobs.append(_who.bind(tid, _next[tid]))
			jobs.append(_ready_now)
	var t0 := Time.get_ticks_usec()
	var most := int(float(Feast.cfg.ms) * 1000.0)
	while not jobs.is_empty():
		var j0 := Time.get_ticks_usec()
		(jobs.pop_front() as Callable).call()
		var took := Time.get_ticks_usec() - j0
		longest_us = maxi(longest_us, took)
		jobs_done += 1
		if Time.get_ticks_usec() - t0 > most:
			break
	made_us += Time.get_ticks_usec() - t0


func _begin(tid: int) -> void:
	var P := {"tid": tid, "groups": [], "lights": [], "lines": [], "ropes": []}
	_next[tid] = P
	jobs.append_array(Feast.front_jobs(field, tid, P))
	jobs.append(func() -> void: Feast.lines(field, tid, P))
	jobs.append(func() -> void:
		if field._walk_marks() == field._walk_seen:
			_first(Feast.way_jobs(field, tid, P))
		else:
			_sig = 0)                                           # (the lanes have just changed: once more, when their map is there)
	if _asked:
		jobs.append(_who.bind(tid, P))


func _who(tid: int, P: Dictionary) -> void:
	if P.has("ways"):
		_first(Feast.folk_jobs(field, tid, P))


func _first(more: Array) -> void:
	for i in range(more.size() - 1, -1, -1):
		jobs.push_front(more[i])


## All plans are there: from now on they are what is drawn.
func _ready_now() -> void:
	if _sig == 0:
		_next = {}
		return
	Feast.plans = _next
	_next = {}
	say()
	_clear()
	for tid in Feast.plans:
		var P: Dictionary = Feast.plans[tid]
		var first := _folk.size()
		var of := {}
		for gi in (P.groups as Array).size():
			var G: Dictionary = P.groups[gi]
			for i in (G.folk as Array).size():
				of[[gi, i]] = _folk.size()
				G.folk[i]["no"] = _folk.size()
				_folk.append([_walker(G, G.folk[i], first + i), G, G.folk[i], Vector3.ZERO, false, -1, 0, 0.0, int(G.folk[i].eyes) + _lights.size() if int(G.folk[i].get("eyes", -1)) >= 0 else -1, true, 0.0])
		var by := {}                                            # (the real lights go where most people stand)
		for G in P.groups:
			by[G.g] = int(by.get(G.g, 0)) + (G.folk as Array).size()
		P["bright"] = by.keys()
		(P.bright as Array).sort_custom(func(a, b): return by[a] > by[b])
		for q in P.lights:
			_lights.append([q, _folk[of[q.who]], 0.0, 0.0, P])
		for q in P.lines:
			_lines.append(q)
		if not (P.ropes as Array).is_empty():
			_ropes[tid] = _rope(P.ropes)
	if not _folk.is_empty():
		_carry = _folk.filter(func(o): return o[2].lamp)
		folk = FeastFolk.new()
		folk.name = "FeastFolk"
		add_child(folk)
		field.movers.more = _walk
		past = FeastPass.new(field)
		for tid in Feast.plans:
			for G in Feast.plans[tid].groups:
				_past_jobs.append(past.family.bind(G))


func _walker(G: Dictionary, F: Dictionary, no: int) -> Walker:
	var w := Walker.new()
	w.no = no
	w.kind = F.kind
	w.tall = F.tall
	w.takes(F.get("way", G.way))
	w.look = F.look
	w.step = F.step
	field.movers.dress(w, true)
	return w


# ---------------------------------------------------------------- the people

## Called by MoversView in every picture of that evening, among its own: whoever is out now, each where the clock has them. Who walks is one of MoversView's own figures; who stands is one of FeastFolk's.
func _walk(M: MoversView, near_sq: float) -> int:
	var t := Coin.clock
	if t < Feast.bell():
		return 0
	_go_round(M, t)
	var speed := Movers.speed_of("people")
	var hang: int = M.hands.hangs()
	var lives := folk.made(M, _folk.size())
	if lives:
		folk.begin()
	var n := 0
	for e in _folk:
		var w: Walker = e[0]
		var F: Dictionary = e[2]
		var st := Feast.where(e[1], F, t, speed)
		e[4] = not st.is_empty()
		if st.is_empty():
			w.had = -9
			continue
		n += 1
		if M.due(w):
			var stands: bool = lives and st.still and float(st.turn) >= 1.0
			w.aside = float(F.by) * (1.0 - float(st.k))
			w.goes_to(float(st.s), st.back, st.still)
			if stands:
				_stands(w, e, F, t)
			else:
				e[5] = -1
				e[9] = true
				if float(st.turn) > 0.0:                                 # (there: they turn to the sea; and away from it)
					w.where.basis = Basis(Vector3.UP, lerp_angle(atan2(w.dir.x, w.dir.y), atan2(F.face.x, F.face.y), float(st.turn))).scaled(Vector3.ONE * w.tall)
			M.placed(w)
			if stands and not e[9]:                                # (who only looks about does it slowly: every second picture is enough, and farther off every third)
				w.every = 2 if w.off2 < near_sq else 3
			elif float(st.k) > 0.0:
				w.every = 1
			if e[5] >= 0:
				e[3] = w.where * folk.hand(w.kind, e[5], e[6], e[7])
			elif F.lamp:
				e[3] = w.where * M.hands.spot(w.kind, w.f, w.on_, "hang").origin
			else:
				e[3] = w.where * Vector3(0.0, 0.95, 0.35)
		if w.hidden or Quality.too_far(w.off2):
			continue
		if e[5] >= 0:
			if (w.no + _turn) % 24 == 0:
				_warm(e, t)
			folk.put(w.kind, w.where, w.look, e[5], e[6], e[7], w.off2 > near_sq, e[10])
			continue
		var look := Color(w.look, w.on_ + (2.0 * hang if F.lamp else 0.0))
		if w.off2 > near_sq:
			M._put_in(w.far_i + w.f, w.where, look)
		else:
			M._put_in(w.near_i + w.f, w.where, look)
			M._put_in(w.shade_i + w.f, w.where, look)
	if lives:
		folk.done()
	return n


## Whoever works and has just set out: how does he get past the people here (FeastPass)? One of them in a picture.
func _go_round(M: MoversView, t: float) -> void:
	if not _past_jobs.is_empty():
		var t0 := Time.get_ticks_usec()
		while not _past_jobs.is_empty() and Time.get_ticks_usec() - t0 < 1000:
			(_past_jobs.pop_front() as Callable).call()
		past_us = maxi(past_us, Time.get_ticks_usec() - t0)
	var L := field.live_view
	if not is_same(L._out_quick, _list):                       # (made anew when somebody has come or gone)
		_list = L._out_quick
		for R in _list:
			_leg(R, t)
	for R in L._out:
		if not R.has("past") or not R.g.g.has("past") and not (R.past as PackedFloat32Array).is_empty():
			_leg(R, t)
	if not is_same(_trips, M._trips_of):
		_trips = M._trips_of
		for w: Walker in M._on_trips:
			if w.end > t:
				_past_jobs.append(_trip.bind(w))


func _leg(R: Dictionary, t: float) -> void:
	if not R.has("W"):
		return
	var key := "%s:%s:%.3f" % [R.tid, R.g.carrier, R.left]
	if _legs.has(key):
		var by: PackedFloat32Array = _legs[key]
		R["past"] = by
		if not by.is_empty():
			if R.has("quick"):
				(R.quick as Walker).round_out = by
			R.g.g["past"] = by
	elif not R.has("past"):
		R["past"] = PackedFloat32Array()
		_past_jobs.append(_look_leg.bind(R, key))


func _look_leg(R: Dictionary, key: String) -> void:
	var v := float(R.W.len) / float(R.takes)
	var start := float(R.sets_out) - NewTime.real_at(field.live_hour()) + Coin.clock + float(R.behind) / v
	var g: Dictionary = R.g.g
	var J := past.way(R.W, start, v, false, float(g.aside), str(g.kind) if str(g.kind) in ["mule", "cart"] else "people", int(g.n), maxf(0.0, (Coin.clock - start) * v + 1.0) if Coin.clock > start else 0.0)
	_go_on(J, func() -> void:
		_legs[key] = J.out
		_leg(R, Coin.clock)
		_they_too(J, start, v))


## Where he could not get past them: whoever of the evening walks there goes aside as well.
func _they_too(J: Dictionary, start: float, v: float) -> void:
	if (J.get("left", {}) as Dictionary).is_empty():
		return
	var B := past.seen_by_them(J, start, v)
	var speed := Movers.speed_of("people")
	for q in (J.left as Dictionary).values():
		var F: Dictionary = q[0]
		var e: Array = _folk[F.no]
		var home: bool = q[1]
		var from: float = Feast.leaves(e[1], F, speed) if home else float(e[1].t0) + float(F.behind) / speed
		var w: Walker = e[0]
		if (w.round_back if home else w.round_out).is_empty():     # (who is on the way round one already goes on so)
			var K := B.way(F.way, from, speed, home, float(F.by), "people", 0, maxf(0.0, (Coin.clock - from) * speed + 1.0) if Coin.clock > from else 0.0, F)
			_past_jobs.append(_go_on.bind(K, func() -> void: w.set("round_back" if home else "round_out", K.out), B))


## A piece of it in each picture, until it is done.
func _go_on(J: Dictionary, then: Callable, by: FeastPass = past) -> void:
	if past == null:
		return
	if by.goes_on(J):
		then.call()
	else:
		_past_jobs.push_front(_go_on.bind(J, then, by))


func _trip(w: Walker) -> void:
	var W := {"path": w.path, "cum": w.cum, "len": w.length}
	if not w.ys.is_empty():
		W["ys"] = w.ys
	if not w.room_out.is_empty():
		W["room"] = [w.room_out, w.room_back]
	var v := w.length / w.walks
	for back in [false, true]:
		var start: float = w.start + (w.walks + w.stay if back else 0.0)
		if start + w.walks > Coin.clock:
			var J := past.way(W, start, v, back, w.aside, "people" if w.folk else w.kind, w.n, maxf(0.0, (Coin.clock - start) * v + 1.0) if Coin.clock > start else 0.0)
			_past_jobs.append(_go_on.bind(J, func() -> void:
				w.set("round_back" if back else "round_out", J.out)
				_they_too(J, start, v)))


## What the lights near them leave on their face and clothes (a very little): those on the water, and the lantern in the hand of somebody beside them.
func _warm(e: Array, t: float) -> void:
	var p := Vector2(e[0].where.origin.x, e[0].where.origin.z)
	var z: Vector3 = e[0].where.basis.z
	var face := Vector2(z.x, z.z).normalized()                  # (only what is before them: a lantern behind somebody leaves their face dark)
	var how := 0.0
	var far := float(Feast.cfg.look.face_m)
	if t > Feast.first_light() - 2.0:
		_float(t)
		for a in _on_water:
			var d: float = (a[0] as Vector2).distance_to(p)
			if d < far and float(a[2]) > 0.0:
				how += float(a[2]) * pow(1.0 - d / far, 2.0) * clampf(0.4 + face.dot(p.direction_to(a[0])), 0.0, 1.0)
	for o in _carry:
		if o[4]:
			var at := Vector2(o[3].x, o[3].z)
			var d := at.distance_to(p)
			if d < far * 0.5:
				how += 0.8 * pow(1.0 - d / (far * 0.5), 2.0) * clampf(0.4 + face.dot(p.direction_to(at)), 0.0, 1.0)
	e[10] = lerpf(e[10], (1.0 - exp(-how)) * float(Feast.cfg.look.face), 0.5)


const SLOW := {"stand": 1, "left": 1, "right": 1, "clasp": 1, "clasp_left": 1, "clasp_right": 1, "lamp": 1, "lamp_left": 1, "lamp_right": 1, "sit": 1, "sit_left": 1, "sit_right": 1, "sit_low": 1, "rest": 1, "rest_left": 1, "rest_right": 1}
## One of them at their place: what they do just now (FeastLife), and where that puts them.
func _stands(w: Walker, e: Array, F: Dictionary, t: float) -> void:
	var eyes := Vector2.INF
	if int(e[8]) >= 0:
		var L: Dictionary = _lights[e[8]][0]
		if t > float(L.t) and t < float(L.out):
			_float(t)
			eyes = _on_water[e[8]][0]
	var h := FeastLife.how(F, t, eyes)
	var face: Vector2 = F.face if h.out <= 0.0 else (F.face as Vector2).slerp(F.out, h.out)
	var p: Vector2 = F.at + (F.out as Vector2) * float(h.ahead)
	w.where = Transform3D(Basis(Vector3.UP, atan2(face.x, face.y) + float(h.yaw)).scaled(Vector3.ONE * w.tall), Vector3(p.x, h.y, p.y))
	if h.step:                                                # (those few steps: the townspeople's own walk, backwards on the way back)
		e[5] = -1
		e[9] = true
		var m := fposmod(float(h.ahead) / w.stride + w.step, 1.0) * w.frames
		w.f = int(m) % w.frames
		w.on_ = m - floorf(m)
		return
	e[9] = not (h.from in SLOW and h.to in SLOW)
	e[5] = folk.at[h.from]
	e[6] = folk.at[h.to]
	e[7] = h.on


# ---------------------------------------------------------------- the lights on the water

## Where all of them are at second t, once a picture: where the plan has them, round a boat that comes by, and not in each other.
func _float(t: float) -> void:
	if _water_at == t:
		return
	_water_at = t
	_on_water.resize(_lights.size())
	for i in _lights.size():
		_on_water[i] = Feast.light_at(_lights[i][0], t)
	if t < Feast.first_light() or Feast.plans.is_empty():
		return
	var eye := field.movers._cam_was.origin
	var reach := 0.0
	for a in _on_water:
		if float(a[2]) > 0.0 and float(a[1]) >= 1.0:
			reach = 1.0
			break
	if reach == 0.0:
		return
	_round_boats(t)
	var apart := float(Feast.cfg.water.apart_m)
	for i in _on_water.size():
		var a: Array = _on_water[i]
		if float(a[2]) <= 0.0 or float(a[1]) < 1.0 or eye.distance_squared_to(Vector3(a[0].x, 0.0, a[0].y)) > 3600.0:   # (from farther off it cannot be told)
			continue
		for k in i:
			var b: Array = _on_water[k]
			var dx: float = a[0].x - b[0].x
			if absf(dx) > apart or float(b[2]) <= 0.0 or float(b[1]) < 1.0:
				continue
			var d := Vector2(dx, a[0].y - b[0].y)
			var far := d.length()
			if far < apart:
				d = d / far if far > 0.001 else Vector2(1, 0)
				a[0] += d * (apart - far) * 0.5
				b[0] -= d * (apart - far) * 0.5


## A boat that comes in or goes out parts them: whatever would lie in its hull lies beside it, and those near it make way.
func _round_boats(t: float) -> void:
	if sea == null:
		return
	if absf(t - _hulls_at) > 2.0:
		_hulls_at = t
		_hulls = []
		for q in sea.floats:
			if is_instance_valid(q.node) and (q.node as Node3D).is_visible_in_tree():
				var o := (q.node as Node3D).global_position
				if Feast.plans.values().any(func(P): return (P.front.mid as Vector2).distance_to(Vector2(o.x, o.z)) < 80.0):
					_hulls.append(q)
	for q in _hulls:
		if not is_instance_valid(q.node):
			continue
		var B := (q.node as Node3D).global_transform
		var at := Vector2(B.origin.x, B.origin.z)
		var fw := Vector2(B.basis.z.x, B.basis.z.z).normalized()
		var side := fw.orthogonal()
		var long := float(q.half_len) + 0.3
		var wide := float(q.half_wid) + 0.3
		var far := pow(long * 1.6, 2.0)
		for i in _on_water.size():
			var a: Array = _on_water[i]
			var d: Vector2 = a[0] - at
			if d.length_squared() > far or float(a[1]) < 1.0:
				continue
			var k := Vector2(d.dot(side) / wide, d.dot(fw) / long)
			var r := k.length()
			if r < 1.6:
				k.x += (0.2 if k.x > 0.0 else -0.2) * (1.0 - r / 1.6)       # (dead ahead of it, too, there is a side to go to)
				k = k.normalized() * (1.0 + r * 0.375)
				a[0] = at + side * k.x * wide + fw * k.y * long


# ---------------------------------------------------------------- the lanterns

## One lantern of paper, 1 high: a round paper body between two dark rings.
static func _lantern() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := [[0.0, 0.20, 0.0], [0.07, 0.22, 0.0], [0.07, 0.24, 1.0], [0.28, 0.38, 1.0], [0.55, 0.40, 1.0], [0.80, 0.32, 1.0], [0.93, 0.20, 1.0], [0.93, 0.19, 0.0], [1.0, 0.17, 0.0]]
	var n := 10
	for r in rows.size() - 1:
		for i in n:
			var q := []
			for c in [[r, i], [r + 1, i], [r + 1, i + 1], [r, i + 1]]:
				var a := TAU * float(c[1] % n) / n
				var R: Array = rows[c[0]]
				q.append([Vector3(cos(a) * R[1], R[0] - 0.5, sin(a) * R[1]), Vector3(cos(a), 0.0, sin(a)), Color(1, 1, 1, R[2]), Vector2(float(c[1]) / n, R[0])])
			for k in [0, 1, 2, 0, 2, 3]:
				st.set_normal(q[k][1])
				st.set_color(q[k][2])
				st.set_uv(q[k][3])
				st.add_vertex(q[k][0])
	return st.commit()


static func _quad() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for u: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		st.set_uv(u)
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(u.x - 0.5, 0.0, u.y - 0.5))
	return st.commit()


func _many(what: String, mesh: Mesh, shader: String, n: int, after: int) -> MultiMeshInstance3D:
	var L: Dictionary = Feast.cfg.look
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % shader)
	m.set_shader_parameter("flame", Color(L.flame[0], L.flame[1], L.flame[2]))
	if shader == "feast_paper":
		m.set_shader_parameter("strength", float(L.strength))
	elif shader == "feast_halo":
		m.set_shader_parameter("size", float(L.halo_m))
		m.set_shader_parameter("far", float(L.halo_far))
	m.render_priority = after
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = shader == "feast_paper"
	mm.mesh = mesh
	mm.instance_count = n
	mm.visible_instance_count = 0
	mm.custom_aabb = AABB(Vector3(-3000, -20, -3000), Vector3(6000, 300, 6000))
	var mi := MultiMeshInstance3D.new()
	mi.name = what
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _rope(ropes: Array) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r: PackedVector3Array in ropes:
		for i in r.size() - 1:
			var d := (r[i + 1] - r[i]).normalized()
			var side := d.cross(Vector3.UP).normalized() * 0.011
			for e: Vector3 in [side, Vector3(0, 0.011, 0)]:
				for p: Vector3 in [r[i] - e, r[i] + e, r[i + 1] + e, r[i] - e, r[i + 1] + e, r[i + 1] - e]:
					st.set_normal(Vector3.UP)
					st.add_vertex(p)
	var mi := MeshInstance3D.new()
	mi.name = "FeastRopes"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.16, 0.12, 0.09)
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi


## Which boats lie in the harbours and have a lantern: looked at again now and then, for some go out at midnight and some come in.
func _look_boats(t: float) -> void:
	_boats_at = t
	_boats = []
	var B: Dictionary = Feast.cfg.boats
	for tid in Feast.plans:
		var mid: Vector2 = Feast.plans[tid].front.mid
		if (Feast.plans[tid].lights as Array).is_empty():
			continue
		for b: Node3D in field.boats_node.get_children():
			var p := Vector2(b.global_position.x, b.global_position.z)
			if not b.visible or b.has_meta("night") or p.distance_to(mid) > float(B.reach_m) or field.height(p.x, p.y) > -0.3 or _boats.any(func(q): return q[0] == b):
				continue
			var k := Feast.rnd([b.get_meta("house", b.name), "lamp"])
			if k > float(B.share):
				continue
			var foot: Array = Rowing.cfg.look.lamp_at if b.has_meta("gozzo_new") else Trades.cfg.night_boats.lamp_at
			_boats.append([b, Vector3(foot[0], float(foot[1]) + 0.18, foot[2]), Feast.bell() + Feast.pick(Feast.cfg.times.boats, k / float(B.share)), k])
	if _boats.size() > 40:
		_boats.resize(40)


func _draw() -> void:
	if Feast.plans.is_empty() or _lines.is_empty() and _folk.is_empty():
		return
	var t := Coin.clock
	var hour := field.live_hour()
	var T: Dictionary = Feast.cfg.times
	if hour < float(T.up[0]):
		if _paper != null:
			_paper.visible = false
		return
	var L: Dictionary = Feast.cfg.look
	if _paper == null:
		var hands := _folk.filter(func(e): return e[2].lamp).size()
		var n := _lines.size() + 40 + hands + _lights.size()
		_paper = _many("Paper", _lantern(), "feast_paper", n, 0)
		_halo = _many("Halo", _quad(), "feast_halo", n, 4)
		_shine = _many("Shine", _quad(), "feast_shine", n, 3)
	_turn += 1
	_paper.visible = true
	for m in [_paper, _halo, _shine]:
		(m.material_override as ShaderMaterial).set_shader_parameter("now", Sea.now())
	for tid in _ropes:
		(_ropes[tid] as Node3D).visible = hour >= float(T.up[0]) + 0.2 and hour < float(T.down[1])
	var paper := _paper.multimesh
	var halo := _halo.multimesh
	var shine := _shine.multimesh
	var n := 0                                                # lanterns, halos and streaks drawn
	var h := 0
	var s := 0
	var how := float(L.halo)
	var wet := float(L.shine)
	var glow := 0.0
	# the harbour's own: they hang still, so their place is set once
	var evening := t > Feast.bell() + float(T.lit[0]) - 1.0
	for q in _lines:
		var there := smoothstep(float(q.up), float(q.up) + 0.03, hour) * (1.0 - smoothstep(float(q.down), float(q.down) + 0.05, hour))
		if there <= 0.0:
			continue
		var lit := Feast.lit(q, t) if evening else 0.0
		if absf(_lit_line - t) > 0.0 or _turn < 3:
			var k := 0.34 * there * (0.9 + 0.25 * float(q.seed))
			paper.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(k, k, k)).rotated(Vector3.UP, float(q.seed) * TAU), (q.at as Vector3) - Vector3(0, k * 0.5, 0)))
			paper.set_instance_color(n, _paper_of(q.seed))
			paper.set_instance_custom_data(n, Color(lit, q.seed, 0, 0))
		n += 1
		if lit > 0.0:
			var c := Transform3D(Basis.IDENTITY, (q.at as Vector3) - Vector3(0, 0.19, 0))
			halo.set_instance_transform(h, c)
			halo.set_instance_custom_data(h, Color(lit * how, q.seed, 0, 0))
			h += 1
			glow += lit
			if q.low:
				shine.set_instance_transform(s, c)
				shine.set_instance_custom_data(s, Color(lit * wet, q.seed, 0, 0))
				s += 1
	_lit_line = t
	if t > Feast.bell():
		# in the hand
		var size := 0.34 * float(Feast.cfg.hand.size)
		for e in _folk:
			if not e[2].lamp or not e[4]:
				continue
			var at: Vector3 = e[3] - Vector3(0, float(Feast.cfg.hand.drop), 0)
			var seed: float = e[2].step
			paper.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(size, size, size)), at))
			paper.set_instance_color(n, _paper_of(seed))
			paper.set_instance_custom_data(n, Color(1, seed, 0, 0))
			n += 1
			halo.set_instance_transform(h, Transform3D(Basis.IDENTITY, at))
			halo.set_instance_custom_data(h, Color(how * 0.8, seed, 0, 0))
			h += 1
		# on the boats
		if _boats_at < 0.0 or absf(t - _boats_at) > 4.0:
			_look_boats(t)
		for b in _boats:
			if not is_instance_valid(b[0]):
				continue
			var lit := smoothstep(float(b[2]), float(b[2]) + 1.5, t) * (1.0 - smoothstep(Feast.bell() + float(T.burnt[1]) - 8.0, Feast.bell() + float(T.burnt[1]), t))
			if lit <= 0.0:
				continue
			var at: Vector3 = (b[0] as Node3D).global_transform * (b[1] as Vector3)
			paper.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(0.34, 0.34, 0.34)), at))
			paper.set_instance_color(n, _paper_of(b[3]))
			paper.set_instance_custom_data(n, Color(lit, b[3], 0, 0))
			n += 1
			var c := Transform3D(Basis.IDENTITY, at)
			halo.set_instance_transform(h, c)
			halo.set_instance_custom_data(h, Color(lit * how, b[3], 0, 0))
			h += 1
			shine.set_instance_transform(s, c)
			shine.set_instance_custom_data(s, Color(lit * wet, b[3], 0, 0))
			s += 1
		# and on the water
		var bob := int(Feast.cfg.water.bob)
		var small := 0.34 * float(Feast.cfg.water.size)
		var some := maxi(1, _lights.size())
		_float(t)
		for i in _lights.size():
			var q: Array = _lights[i]
			var a: Array = _on_water[i]
			if float(a[2]) <= 0.0:
				continue
			var p: Vector2 = a[0]
			if sea != null and (posmod(i - _turn * bob, some) < bob or q[2] == 0.0):
				q[2] = sea.height_at(p)
			q[3] = lerpf(q[3], q[2], 0.12)
			var at := Vector3(p.x, float(q[3]) + small * 0.42, p.y)
			if float(a[1]) < 1.0:                               # (from the hand down to it: from where the hand let it go)
				at = (q[1][3] if t < float(q[0].t) else _let_go(q[1])).lerp(at, smoothstep(0.0, 1.0, float(a[1])))
			var seed: float = q[0].seed
			paper.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(small, small, small)), at))
			paper.set_instance_color(n, _paper_of(seed))
			paper.set_instance_custom_data(n, Color(a[2], seed, 0, 0))
			n += 1
			var c := Transform3D(Basis.IDENTITY, at)
			halo.set_instance_transform(h, c)
			halo.set_instance_custom_data(h, Color(float(a[2]) * how, seed, 0, 0))
			h += 1
			if float(a[1]) >= 1.0:
				shine.set_instance_transform(s, c)
				shine.set_instance_custom_data(s, Color(float(a[2]) * wet, seed, float(q[3]), 0))
				s += 1
		if t >= Feast.first_light():
			for tid in Feast.plans:
				if not (Feast.plans[tid].lights as Array).is_empty() and t >= float(Feast.plans[tid].lights[0].t) + float(Feast.cfg.water.lower_s):
					Feast.watch(tid, hour)
	paper.visible_instance_count = n
	halo.visible_instance_count = h
	shine.visible_instance_count = s
	_shine.visible = s > 0
	_halo.visible = h > 0
	_real_lights(t, glow)


## Where the hand is when somebody bends down and lets the light go.
func _let_go(e: Array) -> Vector3:
	var F: Dictionary = e[2]
	if folk == null or folk.at.is_empty() or not F.has("sets"):
		return e[3]
	var p: Vector2 = F.at + (F.out as Vector2) * float(F.sets.ahead)
	var k: int = folk.at["stoop"]
	return Transform3D(Basis(Vector3.UP, atan2(F.out.x, F.out.y)).scaled(Vector3.ONE * float(F.tall)), Vector3(p.x, F.sets.y, p.y)) * folk.hand(F.kind, k, k, 0.0)


static func _paper_of(k: float) -> Color:
	var P: Array = Feast.cfg.look.papers
	var c: Array = P[int(k * 997.0) % P.size()]
	return Color(c[0], c[1], c[2], 1.0)


## Three small real lights in the harbour the camera is nearest to: two over the people, one low over the lights on the water.
func _real_lights(t: float, glow: float) -> void:
	var L: Dictionary = Feast.cfg.look
	if glow <= 0.0 and _lamps.is_empty():
		return
	while _lamps.size() < int(L.lamps):
		var l := OmniLight3D.new()
		l.light_color = Color(L.flame[0], L.flame[1], L.flame[2]).lerp(Color.WHITE, 0.15)
		l.omni_range = float(L.lamp_range)
		l.omni_attenuation = 1.2
		l.light_specular = 0.3
		l.shadow_enabled = false
		l.visible = false
		add_child(l)
		_lamps.append(l)
	var eye := field.movers._cam_was.origin
	var best := {}
	for tid in Feast.plans:
		var P: Dictionary = Feast.plans[tid]
		if P.front.mid != Vector2.INF and (best.is_empty() or Vector2(eye.x, eye.z).distance_squared_to(P.front.mid) < Vector2(eye.x, eye.z).distance_squared_to(best.front.mid)):
			best = P
	for i in _lamps.size():
		var l := _lamps[i]
		var how := 0.0
		var at := Vector3.ZERO
		if i < _lamps.size() - 1:
			var g: Array = best.get("bright", [])
			if i < g.size():
				var p: Vector2 = g[i]
				at = Vector3(p.x, maxf(0.0, field.height(p.x, p.y)) + float(L.lamp_high), p.y)
				how = clampf(glow / 12.0, 0.0, 1.0)
		else:
			var sum := Vector2.ZERO
			var n := 0.0
			for w in _on_water.size() if t > Feast.bell() else 0:
				if not is_same(_lights[w][4], best):
					continue
				var a: Array = _on_water[w]
				if float(a[2]) > 0.0:
					sum += (a[0] as Vector2) * float(a[2])
					n += float(a[2])
			if n > 0.0:
				at = Vector3(sum.x / n, 1.4, sum.y / n)
				how = clampf(n / 14.0, 0.0, 1.0)
		l.visible = how > 0.01
		if l.visible:
			l.global_position = at
			l.light_energy = float(L.lamp_energy) * how
