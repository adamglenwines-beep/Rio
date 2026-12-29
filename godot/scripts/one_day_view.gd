class_name OneDayView
extends Node
## DAY1 (29 Dec 2026): the camera that goes along with somebody, the line at the foot of the picture with their day so far over it, and the click that begins it. Who it is and what is true of them: one_day.gd.
## Where they are comes from the rules (the trips, the live loads' ways), never from what is drawn. Words and numbers: data/one_day.json. Nobody followed: one comparison a picture.

const Roofs := preload("res://scripts/one_day_roofs.gd")

var f                                     # the field
var who := {}                             # OneDay's person, {} = nobody
var state := {}                           # what they do now (OneDay.now)
var said := ""                            # the line as it stands
var rows := []                            # and their day so far
var roofs: Roofs
var us := 0                               # how long the last picture took, in microseconds (for timings)

var _cam: Camera3D
var _way := {}                            # the way they are on: {"path", "cum", "ys", "len", "from", "to" (metres at which they come out of a door, and go in)}
var _ride := {}                           # the same as LiveView has it, for who goes by name
var _s := 0.0                             # metres along it
var _to := 1.0                            # 1 = towards its end, -1 = back
var _at := Vector3.ZERO                   # their feet (at a door: before it)
var _look_in := 0.0
var _rows_for := []
var _first := true
var _rows_in := 0.0
var _door := {}                           # place -> where one stands before its door

# the camera: where it is, and how fast each goes
var _aim := Vector3.ZERO
var _aim_v := Vector3.ZERO
var _yaw := 0.0
var _yaw_v := 0.0
var _pitch := 0.0
var _pitch_v := 0.0
var _dist := 11.0
var _arm := 11.0
var _arm_v := 0.0
var _want_yaw := 0.0
var _want_pitch := 0.0                    # how the player has it, or the usual
var _want_dist := 11.0
var _hand := false                        # the player has turned it: it stays as he has it
var _plan := {}                           # metre of the way -> [which way, how steep, how far off] it is best looked at from there (_planned): worked out a few metres ahead of them, so that the camera is up before the roof comes
var _plan_for := []
var _glide := {}                          # on its way to them: {"aim", "yaw", "pitch", "dist", "t", "s"}
var _put := []                            # what was last written into the camera: another hand on it lets them go

var _box: PanelContainer
var _list: VBoxContainer
var _line: Label
var _fade := 1.0
var _looked := 0.0
var _hand_cursor := false


func _init(field_ = null) -> void:
	f = field_
	name = "OneDay"
	process_priority = 4                                       # after the walkers are drawn: the camera and the one it looks at in the same picture
	OneDay.ready()
	OneDay.forget()


static func C() -> Dictionary:
	return OneDay.cfg.camera


## A new game: nobody is followed, and nobody has done anything yet.
func forget() -> void:
	let_go()
	OneDay.forget()
	roofs = null
	_door = {}


func on() -> bool:
	return not who.is_empty()


# ---------------------------------------------------------------- the click

## The person under this spot of the screen, or {}. Only when it is really on them, not hidden, and the nearest to the camera if there are more.
func under(pos: Vector2) -> Dictionary:
	var cam: Camera3D = f.cam
	if cam == null or f.live_view == null:
		return {}
	var hour: float = f.live_hour()
	var near := []                                             # [what, w (as Movers.where), how far to the side, a child?]
	for c in f.live_view.carriers:
		if not str(c.ld.who) in ["mule", "cart"] and _close(c.at, pos, cam):
			var W: Dictionary = f.live_view.where_load(c.ld, LiveFish.towns[c.tid], hour)
			var w: Dictionary = W.get("w", {})
			if not w.is_empty():
				near.append([c, w, float(f.live_view._figure(str(c.ld.who), str(c.carrier), [c.ld.left, c.ld.arrive, c.back], "", 0, str(c.ld.who) == "handcart").g.aside) + float(W.by), str(c.ld.who) == "child"])
	if LiveFish.on() and RealCarry.on:
		for q in f.angling().walking(hour):
			var w: Dictionary = f.live_view.where_load(q[1], q[0], hour).get("w", {})
			if not w.is_empty() and _close(Vector3(w.at.x, w.y, w.at.y), pos, cam):
				near.append([{"tid": LiveFish.towns.find_key(q[0]), "carrier": q[1].carrier, "ld": q[1], "back": false}, w, float(f.live_view._figure("person", str(q[1].carrier), [], "", 0).g.aside), false])
	for t in (f.movers.trips if MoversView.on and f.movers != null else []):
		if t.kind == "people" and Coin.clock >= float(t.start) and Coin.clock <= float(t.end):
			var w := Movers.where(t, Coin.clock)
			if bool(w.seen) and _close(Vector3(w.at.x, w.y, w.at.y), pos, cam):
				near.append([t, w, float(t.aside), false])
	var K: Dictionary = OneDay.cfg.click
	var best := {}
	var bd := INF
	for e in near:
		var w: Dictionary = e[1]
		var side := float(e[2])
		if w.has("room") or e[0].has("room"):
			var room: PackedFloat32Array = (w.room if w.has("room") else e[0].room)[1 if bool(w.back) else 0]
			side = minf(side, lerpf(room[int(w.i) - 1], room[int(w.i)], float(w.u)))
			if side < 0.0 and w.has("room"):
				room = w.room[0 if bool(w.back) else 1]
				side = maxf(side, -lerpf(room[int(w.i) - 1], room[int(w.i)], float(w.u)))
		var at: Vector2 = (w.at as Vector2) + Vector2(-w.dir.y, w.dir.x) * side
		var feet := Vector3(at.x, float(w.y), at.y)
		var tall := float(K.tall_child if e[3] else K.tall)
		var a := cam.unproject_position(feet)
		var b := cam.unproject_position(feet + Vector3(0, tall, 0))
		var px := cam.unproject_position(feet + cam.global_basis.x * float(K.wide)).distance_to(a)
		var d := cam.global_position.distance_to(feet)
		if d >= bd or a.distance_to(b) < float(K.least_px) or Geometry2D.get_closest_point_to_segment(pos, a, b).distance_to(pos) > px + float(K.px):
			continue
		if not _roofs().sees(cam.global_position, feet + Vector3(0, tall * 0.7, 0)):
			continue
		bd = d
		best = {"it": e[0], "at": feet, "tall": tall, "px": (a + b) * 0.5}
	return best


func _close(at: Vector3, pos: Vector2, cam: Camera3D) -> bool:
	if cam.is_position_behind(at):
		return false
	var a := cam.unproject_position(at + Vector3(0, 0.9, 0))
	return a.distance_to(pos) < 14.0 + 1.6 * a.distance_to(cam.unproject_position(at - cam.global_basis.y * 0.9 + Vector3(0, 0.9, 0)))


## A click with no tool in hand. True: it was on somebody, and the camera goes with them now.
func click(pos: Vector2) -> bool:
	var u := under(pos)
	if u.is_empty():
		let_go()
		return false
	follow(person(u.it))
	return true


func person(it: Dictionary) -> Dictionary:
	if not it.has("carrier"):
		return OneDay.by_walk(f, it)
	var a := float(it.ld.left)
	var b := float(it.ld.arrive)
	return OneDay.by_name(f, int(it.tid), str(it.carrier), 2.0 * a - b if it.back else a, b if it.back else 2.0 * b - a)


## The pointer moves with no tool in hand: a hand over somebody who can be clicked.
func points(pos: Vector2) -> void:
	var now := Time.get_ticks_msec() * 0.001
	if now - _looked < float(OneDay.cfg.click.look_s):
		return
	_looked = now
	_cursor(f.tool == "select" and not under(pos).is_empty())


func _exit_tree() -> void:
	_cursor(false)


func _cursor(hand: bool) -> void:
	if hand != _hand_cursor:
		_hand_cursor = hand
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hand else Input.CURSOR_ARROW)


# ---------------------------------------------------------------- with them, and not any more

func follow(P: Dictionary) -> void:
	if OneDay.same(P, who):
		return
	_cam = f.cam
	var c := C()
	var was := on()
	who = P
	state = {}
	_rows_for = []
	_first = true
	_ride = {}
	_way = {}
	_roofs().look()
	if not was:                                                # from where the player has it
		_cam._take_over()
		_aim = _cam.cur_target
		_yaw = _cam.cur_yaw
		_pitch = _cam.cur_pitch
		_dist = _cam.cur_dist
		_arm = _dist
	_want_dist = clampf(_dist, float(c.nearest), float(c.dist)) if not was else _want_dist
	_want_pitch = deg_to_rad(float(c.pitch)) if not was else _want_pitch
	_hand = _hand and was
	_yaw_v = 0.0
	_pitch_v = 0.0
	_arm_v = 0.0
	_aim_v = Vector3.ZERO
	_cam.led = self
	_put = []
	_look()
	_go_to_them()
	LastActs.did("goes with somebody")


## The camera stands where the player's own would, and is his again. False: nobody was followed.
func let_go() -> bool:
	if not on():
		return false
	who = {}
	state = {}
	rows = []
	said = ""
	_way = {}
	_ride = {}
	_glide = {}
	if _led != null:
		_led.led = false
	_led = null
	_led_ride.erase("led")
	_led_ride = {}
	_led_no = -1
	if _box != null:
		_box.visible = false
	if _cam != null and is_instance_valid(_cam):
		_cam.led = null
		if _untouched():
			_cam._take_over()
	return true


func _untouched() -> bool:
	return _put.is_empty() or _put[0] == _cam.target and _put[1] == _cam.yaw and _put[2] == _cam.pitch and _put[3] == _cam.dist


## The camera glides to them from where it is now.
func _go_to_them() -> void:
	var c := C()
	var from := {"aim": _aim, "yaw": _yaw, "pitch": _pitch, "dist": _arm}
	_aim = _at + Vector3(0, float(c.up), 0)
	_aim_v = Vector3.ZERO
	_dist = _want_dist
	_plan = {}
	_goals = {}
	_plan_for = []
	_lift = 0.0
	_lean = Vector2.ZERO
	_push = Vector2.ZERO
	_had_s = _s
	var to := _goal(true)
	_yaw = to[0]
	_yaw_v = 0.0
	_pitch = to[1]
	_pitch_v = 0.0
	_arm = to[2]
	_arm_v = 0.0
	var far: float = (from.aim as Vector3).distance_to(_aim) + absf(float(from.dist) - _arm)
	from["s"] = clampf(far / float(c.glide[2]), float(c.glide[0]), float(c.glide[1]))
	from["t"] = 0.0
	from["lift"] = clampf((from.aim as Vector3).distance_to(_aim) / 30.0, 0.0, 1.0)
	_glide = from


## Turned, tilted or zoomed by the player (orbit_camera). True: that was for here; false: he moves the map himself, so they are let go and the camera does as always.
func steers(e: InputEvent) -> bool:
	if e is InputEventMouseMotion:
		if (e.button_mask & MOUSE_BUTTON_MASK_MIDDLE) != 0 or ((e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 and e.alt_pressed):
			turn(-e.relative.x * 0.005, -e.relative.y * 0.005)
			return true
		if e.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			let_go()
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		zoom(0.88 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 0.88)
		return true
	elif e is InputEventMagnifyGesture:
		zoom(1.0 / e.factor)
		return true
	elif e is InputEventPanGesture:
		turn(-e.delta.x * 0.02, -e.delta.y * 0.02)
		return true
	return false


func turn(by_yaw: float, by_pitch: float) -> void:
	_hand = true
	_yaw += by_yaw
	_want_yaw = _yaw
	_yaw_v = 0.0
	_want_pitch = clampf(_want_pitch + by_pitch, deg_to_rad(float(C().steepest)), deg_to_rad(-10.0))
	_pitch = clampf(_pitch + by_pitch, deg_to_rad(-88.0), deg_to_rad(-8.0))


func zoom(by: float) -> void:
	_want_dist = clampf(_want_dist * by, 3.5, float(C().farthest))


# ---------------------------------------------------------------- where they are

func _roofs() -> Roofs:
	if roofs == null:
		roofs = Roofs.new(f)
	return roofs


## What do they do now? Asked a few times a second, and when a walk is over.
func _look() -> void:
	_look_in = 0.2
	if not OneDay.lives(f, who) or who.by == "walk" and not MoversView.on:
		let_go()
		return
	if who.by == "walk" and not _still_there():
		return
	var hour: float = f.live_hour()
	var was := state
	state = OneDay.now(f, who, hour)
	if state.over and str(who.get("crew", "")) == "others" and OneDay.crew_at(f, who, hour) != "others":   # (their boat is back: from now on that name is another's, and nobody knows where this one went)
		let_go()
		return
	if state.get("leg", {}) != {}:
		who["last_at"] = str(state.leg.to)
		if _ride.is_empty() or _ride.from != str(state.leg.from) or _ride.to != str(state.leg.to) or _ride.left != float(state.leg.left) or _ride.get("sig") != str(f._live_sig):
			_ride = f.live_view._ride(state.leg, LiveFish.towns[who.tid], false)
			_ride["sig"] = str(f._live_sig)
			if _ride.has("W"):
				_on_way(_ride.W)
			elif _ride.has("a"):
				var p := PackedVector2Array([_ride.a, _ride.b])
				_on_way({"path": p, "cum": PackedFloat32Array([0.0, maxf(0.5, p[0].distance_to(p[1]))]), "len": maxf(0.5, p[0].distance_to(p[1]))})
	elif state.get("walk", {}).has("t"):
		_on_way(state.walk.t)
	elif state.get("walk", {}).has("way"):
		_on_way(state.walk.way)
	var had := _at
	_where()
	if was.is_empty():
		pass
	elif had.distance_to(_at) > float(C().gone_far) * maxf(1.0, GameClock.times() * 0.3):   # (the rules have them somewhere else now, and nobody saw them go)
		_go_to_them()
	_tell(was)


## The trips of the day were worked out again: is this walk still there? The same person has the same home, the same errand and the same hour. While they walk it may be the walk that took its place, if it is close by.
func _still_there() -> bool:
	var L: Array = f.movers.trips
	if L.any(func(t): return is_same(t, who.trip)):
		return true
	var best := {}
	var bd := INF
	for t in L:
		if t.kind != "people" or OneDay.why_of(t) != who.why or (t.path[0] as Vector2).distance_to(who.home) > 0.5:
			continue
		var d := absf(float(t.start) - float(who.start))
		if d < bd:
			bd = d
			best = t
	if bd > 0.06:
		var w := Movers.where(best, Coin.clock) if not best.is_empty() else {"seen": false}
		if not bool(w.seen) or (w.at as Vector2).distance_to(Vector2(_at.x, _at.z)) > float(C().gone_far):
			if state.get("over", false) and OneDay._house_at(f, who.home) != {}:   # at home: nobody can say who comes out next, so it ends with the day
				who["trip"] = who.trip.duplicate() if not who.has("lost") else who.trip
				who["lost"] = true
				if Coin.clock < float(who.trip.start):
					let_go()
					return false
				return true
			let_go()
			return false
	who.trip = best
	who.start = float(best.start)
	return true


func _on_way(W: Dictionary) -> void:
	if is_same(_way.get("of"), W):
		return
	_way = {"of": W, "path": W.path, "cum": W.cum, "ys": W.get("ys", PackedFloat32Array()), "len": float(W.len), "from": 0.0, "to": float(W.len)}
	var R := _roofs()
	var a := 0.0
	while a < float(_way.len) * 0.5 and R.covered(_spot(a)):
		a += 0.3
	var b := float(_way.len)
	while b > float(_way.len) * 0.5 and R.covered(_spot(b)):
		b -= 0.3
	_way.from = a if a < float(_way.len) * 0.5 else 0.0
	_way.to = b if b > float(_way.len) * 0.5 else float(_way.len)


func _spot(s: float) -> Vector3:
	var cum: PackedFloat32Array = _way.cum
	var path: PackedVector2Array = _way.path
	var i := clampi(cum.bsearch(s), 1, cum.size() - 1)
	var u := clampf((s - cum[i - 1]) / maxf(0.0001, cum[i] - cum[i - 1]), 0.0, 1.0)
	var p := path[i - 1].lerp(path[i], u)
	var ys: PackedFloat32Array = _way.ys
	return Vector3(p.x, lerpf(ys[i - 1], ys[i], u) if ys.size() == path.size() else maxf(0.0, PlotField.height(p.x, p.y)), p.y)


## Their place at this moment.
func _where() -> void:
	if state.get("over", true):
		_rests()
		return
	_to = 1.0
	if state.leg != {}:
		if _ride.is_empty():
			return
		var q: Dictionary = f.live_view._rides_at(_ride, f.live_hour())
		_s = float(q.w.walked) if q.has("w") else clampf(inverse_lerp(float(_ride.left), float(_ride.arrive), f.live_hour()), 0.0, 1.0) * float(_way.len)
	elif state.walk.has("t"):
		var w := Movers.where(who.trip, Coin.clock)
		if not bool(w.seen):
			_look_in = 0.0
			return
		_s = float(w.walked)
		if not str(state.does).ends_with("_back" if bool(w.back) else "_at" if bool(w.still) else "_out"):   # (arrived, or turned round: a new line)
			_look_in = 0.0
		if bool(w.back):
			_s = 2.0 * float(_way.len) - _s
			_to = -1.0
		elif bool(w.still) and Coin.clock > float(who.trip.end) - float(_way.len) / maxf(0.1, float(who.trip.speed)) - 2.0:   # (about to turn round)
			_to = -1.0
	else:
		_s = float(state.walk.s)
	_s = clampf(_s, float(_way.from), float(_way.to))
	_at = _spot(_s)


## Indoors, or waiting: the camera stays before the door they went in by. Only when that is not where the rules have them it goes there.
func _rests() -> void:
	var at = state.at
	if at == null:
		return
	var key := str(at)
	if not _door.has(key):
		var p = at if at is Vector2 else f.live_view.spot_of(at, LiveFish.towns.get(who.tid, {}))
		if p == null:
			return
		if not _way.is_empty():                                 # (the end they have just come to)
			for end in [["to", -1], ["from", 0]]:
				if (_way.path[end[1]] as Vector2).distance_to(p) < 3.0:
					_door[key] = [_spot(_way[end[0]]), p]
		if not _door.has(key):
			_door[key] = [_roofs().before(p, f), p]
	_at = _door[key][0]


# ---------------------------------------------------------------- the picture

func _process(dt: float) -> void:
	if _hand_cursor and f.tool != "select":
		_cursor(false)
	if who.is_empty():
		return
	var t0 := Time.get_ticks_usec()
	_step(minf(dt, 0.1))
	us = Time.get_ticks_usec() - t0


func _step(dt: float) -> void:
	if f.tool != "select" or f.cam != _cam or not _untouched():
		let_go()
		return
	_look_in -= dt
	var over: bool = _look_in <= 0.0 or state.leg != {} and (f.live_hour() >= float(state.leg.arrive) or not _ride.is_empty() and float(state.leg.left) != float(_ride.left))
	if over:
		_look()
		if not on():
			return
	_where()
	_in_full()
	_camera(dt)
	if _fade < 1.0 and _line != null:
		_fade = minf(1.0, _fade + dt / float(OneDay.cfg.line.changes_s))
		_line.modulate.a = _fade


var _led: Walker = null
var _led_ride := {}
## FPS2 lets who is far off or out of sight rest for some pictures. Not the one the camera goes with: drawn in full steps, also when the camera has just been elsewhere.
func _in_full() -> void:
	var w: Walker = null
	var R := {}
	if who.by == "name":
		var leg: Dictionary = state.get("leg", {})
		if not leg.is_empty():                                  # (LiveView keeps a load by its number, a way back by the carrier's name, and those with a rod by both)
			var rod := str(leg.get("id", "")).begins_with("rod")
			var all: Dictionary = f.live_view._rides.get("rods" if rod else who.tid, {})
			R = all.get("%s:%s" % [leg.id, leg.carrier] if rod else leg.id if leg.has("items") else who.id, {})
			w = R.get("quick")
	elif is_same(f.movers._trips_of, f.movers.trips) and f.movers._on_trips.size() == f.movers.trips.size():
		var T: Array = f.movers.trips
		if _led_no < 0 or _led_no >= T.size() or not is_same(T[_led_no], who.trip):
			_led_no = T.find_custom(func(t): return is_same(t, who.trip))
		if _led_no >= 0:
			w = f.movers._on_trips[_led_no]
	if w != _led:
		if _led != null:
			_led.led = false
		if w != null:
			w.led = true
		_led = w
	if not is_same(R, _led_ride):
		_led_ride.erase("led")
		if not R.is_empty():
			R["led"] = true
		_led_ride = R


var _led_no := -1                      # the place of their walk in the list of today


## Which way they are walking at metre `s` of their way, looked at over a few metres, so that a bend is a slow turn. NAN: not to say.
func _heads(s: float) -> float:
	var c := C()
	var a := _spot(clampf(s - _to * float(c.behind_m), float(_way.from), float(_way.to)))
	var b := _spot(clampf(s + _to * float(c.ahead_m), float(_way.from), float(_way.to)))
	var d := Vector2(b.x - a.x, b.z - a.z)
	return atan2(-d.x, -d.y) if d.length() > 1.8 else NAN


## The best view on metre `m` of their way: [which way, how steep, how far off]: behind them, and so steep that no roof and no hill is in between; where nothing is steep enough, nearer.
func _planned(m: int) -> Array:
	if not _plan.has(m):
		var s := clampf(float(m), float(_way.from), float(_way.to))
		var yaw := _want_yaw if _hand else _heads(s)
		if is_nan(yaw):                                        # (the last steps to the door: as before)
			var back: Array = _plan.get(m - int(_to), [])
			yaw = _want_yaw if back.is_empty() else float(back[0]) - float(back[3])
		var b: Array = _plan.get(m - int(_to), [])
		var v := _roofs().best(_spot(s) + Vector3(0, float(C().up), 0), yaw, _want_pitch, _dist, b[3] if b.size() > 3 and not _hand else 0.0, not _hand)
		_plan[m] = [v[1], v[2], v[3], wrapf(float(v[1]) - yaw, -PI, PI)]
	return _plan[m]


## Where the camera wants to be when they are at metre `s`: [which way, how steep, how far off]; the metres around it count too, so that it is up before the roof comes. `most` = so many new metres may be worked out.
func _goal_at(s: float, most := 99) -> Array:
	var c := C()
	var m0 := clampi(roundi(s), int(_way.from), ceili(float(_way.to)))
	if _goals.has(m0):
		return _goals[m0]
	var steep := _want_pitch
	var far := _dist
	var whole := true
	for i in range(int(c.plan_ahead) + int(c.plan_behind) + 1):
		var m := m0 + (i if i <= int(c.plan_ahead) else int(c.plan_ahead) - i) * int(_to)
		if m < int(_way.from) or m > ceili(float(_way.to)):
			continue
		if not _plan.has(m):
			if most <= 0:
				whole = false
				continue
			most -= 1
		var v := _planned(m)
		steep = minf(steep, v[1])
		far = minf(far, v[2])
	if not _plan.has(m0):
		return []
	var g := [_plan[m0][0], steep, far]
	if whole:
		_goals[m0] = g
	return g


## Where it wants to be now.
func _goal(now := false) -> Array:
	var c := C()
	if not _way.is_empty() and not state.get("over", true):
		var key := [_way.of, _to, _hand, snappedf(_want_yaw, 0.02) if _hand else 0.0, snappedf(_dist, 0.4), snappedf(_want_pitch, 0.02)]
		if _plan_for.is_empty() or not is_same(_plan_for[0], key[0]) or _plan_for.slice(1) != key.slice(1):
			_plan_for = key
			_plan = {}
			_goals = {}
		var g := _goal_at(_s, 99 if now else 1)
		if g.is_empty():
			g = [_want_yaw, _want_pitch, _dist]
		if not _hand:
			_want_yaw = g[0]
		return g
	if now and not _hand and state.get("at") != null and _door.has(str(state.at)):   # (before a door nobody was seen going in by: towards it)
		var d: Vector2 = (_door[str(state.at)][1] as Vector2) - Vector2(_at.x, _at.z)
		if d.length() > 0.5:
			_want_yaw = atan2(-d.x, -d.y)
	var b := _roofs().best(_at + Vector3(0, float(c.up), 0), _want_yaw, _want_pitch, _dist, 0.0, now and not _hand)
	if now and not _hand:
		_want_yaw = b[1]
	return [_want_yaw, b[2], b[3]]


## One step of the camera `cam` = [aim, its speed, which way, .., how steep, .., how far off, ..] towards `aim` and `to`; `lift` (0 to 1) = so far up over the roofs instead, (0 to -1) = so much nearer. `lean` = so much steeper and so much farther than that (PAIR1).
func _moves(K: Array, aim: Vector3, to: Array, lift: float, fast: float, dt: float, lean := Vector2.ZERO) -> void:
	var c := C()
	var q := _damp3(K[0], aim, K[1], float(c.aim_s) / fast, dt)
	K[0] = q[0]
	K[1] = q[1]
	q = _damp(K[2], K[2] + wrapf(float(to[0]) - K[2], -PI, PI), K[3], float(c.yaw_s) / fast, dt, deg_to_rad(float(c.yaw_most)) * fast)
	K[2] = q[0]
	K[3] = q[1]
	var up := maxf(lift, 0.0)
	var steep := maxf(lerpf(to[1], minf(to[1], deg_to_rad(float(c.steepest))), up) + lean.x, -1.5)
	q = _damp(K[4], steep, K[5], (float(c.flat_s) if steep > K[4] else float(c.steep_s) * (1.0 - 0.5 * up)) / fast, dt)
	K[4] = q[0]
	K[5] = q[1]
	var far := maxf((lerpf(to[2], maxf(to[2], _high), up) if lift >= 0.0 else lerpf(to[2], minf(to[2], float(c.arm_least) + 1.0), -lift)) + lean.y, minf(to[2], float(c.arm_least)))
	q = _damp(K[6], far, K[7], float(c.arm_in_s if far < K[6] else c.arm_out_s) / fast, dt)
	K[6] = q[0]
	K[7] = q[1]


static func _eye(K: Array) -> Vector3:
	return K[0] + Roofs._dir(K[2], K[4]) * float(K[6])


## If the camera goes on like this with so much `lift`: how many steps are clear before it comes into a wall (tries = all)? It is tried beforehand, step by step, along the way they will walk.
func _clear_with(lift: float, best: Array, fast: float, lean := Vector2.ZERO) -> int:
	var c := C()
	var K := _k.duplicate()
	var grows := float(c.tries_grow)                           # (PAIR1: the first steps are short: a corner of a roof that is near is not stepped over)
	var dt := float(c.tries_s) * (grows - 1.0) / (pow(grows, int(c.tries)) - 1.0) / fast
	var gone := 0.0
	var walks: bool = not _way.is_empty() and not state.get("over", true)
	for i in int(c.tries):
		var aim := _at
		var to := best
		if walks:
			var s := clampf(_s + _to * _pace * (gone + dt), float(_way.from), float(_way.to))
			aim = _spot(s)
			var g := _goal_at(s, 0)
			to = best if g.is_empty() else g
		_moves(K, aim + Vector3(0, float(c.up), 0), to, lift, fast, dt, lean)
		gone += dt
		if roofs.inside(_eye(K), 0.25):
			_hits = K
			_hits_in = gone * fast
			return i
		dt *= grows
	return int(c.tries)


var _hits := []                           # the camera as it would be where it comes into the wall, and in how many seconds
var _hits_in := 0.0
var _lean := Vector2.ZERO                 # PAIR1: how much steeper (radians) and farther (metres) than planned it goes, so that it is past a wall's corner before it gets there
## No way that is known is clear to the end: a little steeper, nearer or farther still, begun now, so that it glides past instead of being set over it at the last moment.
func _leans(best: Array, fast: float, n: int) -> int:
	var c := C()
	for i in 2:
		n = _clear_with(_lift, best, fast, _lean)
		if n >= int(c.tries):
			return n
		var e := roofs.open_by(_hits[0], _hits[2], _hits[4], _hits[6], 0.35)
		var x := 2.0 * _hits_in / float(c.steep_s)
		var y := 2.0 * _hits_in / float(c.arm_out_s if e[1] > _hits[6] else c.arm_in_s)
		var more := Vector2((e[0] - _hits[4]) / maxf(0.15, 1.0 - (1.0 + x) * exp(-x)), (e[1] - _hits[6]) / maxf(0.15, 1.0 - (1.0 + y) * exp(-y)))
		var to := _lean + Vector2(clampf(more.x, -0.6, 0.0), clampf(more.y, -4.0, 4.0))
		to = Vector2(clampf(to.x, -1.0, 0.0), clampf(to.y, -8.0, 8.0))
		var k := _clear_with(_lift, best, fast, to)
		if k < n:
			return n
		n = k
		_lean = to
	return n


var _k := []                              # the camera: [aim, its speed, which way, its speed, how steep, .., how far off, ..]
var _goals := {}
var _lift := 0.0
var _high := 12.0                         # so far off one is over every roof around them
var _pace := 0.7                          # metres a second they walk
var _had_s := 0.0
var _try := 0
var _push := Vector2.ZERO
var _looks_in := 1.0


func _camera(dt: float) -> void:
	var c := C()
	var R := _roofs()
	var fast := clampf(GameClock.times(), 1.0, float(c.fast))
	_looks_in -= dt
	if _looks_in <= 0.0:                                       # PAIR1: a house that has grown while they are followed
		_looks_in = 1.0
		if R.look():
			_plan_for = []
	R.rise(dt * fast)
	_dist = lerpf(_dist, _want_dist, 1.0 - exp(-6.0 * dt))
	var best := _goal()
	_pace = lerpf(_pace, clampf(absf(_s - _had_s) / dt, 0.0, 20.0), 1.0 - exp(-5.0 * dt))
	_had_s = _s
	_k = [_aim, _aim_v, _yaw, _yaw_v, _pitch, _pitch_v, _arm, _arm_v]
	_try += 1
	if _try % (3 if _lift == 0.0 and _lean == Vector2.ZERO else 2) != 0:
		pass                                                   # (every second or third picture is often enough)
	else:
		var all := int(c.tries)
		var n := _clear_with(_lift, best, fast, _lean)
		if n < all:                                             # the way that is clear for longest: as planned, up over the roofs by so much, or nearer (below 0)
			_high = R.over(_at, float(c.up)) / sin(-deg_to_rad(float(c.steepest)))
			var was := _lift
			var tried := false
			for x in c.lifts:
				if x > 0.5 and was <= 0.5 and not tried:           # (PAIR1: before it goes up to look down from right above: a little steeper, nearer or farther)
					tried = true
					var lean := _lean
					var k := _leans(best, fast, n)
					if k >= all:
						n = k
						break
					_lean = lean
				var k := _clear_with(x, best, fast, _lean) if x != was else n
				if k > (n * 1.3 if x * was < 0.0 else float(n)):   # (PAIR1: on its way up it does not turn round for a little)
					n = k
					_lift = x
				if n >= all:
					break
			if n < all:
				_leans(best, fast, n)
		elif _lift != 0.0 and _try % 12 == 0:
			var less := move_toward(_lift, 0.0, 0.25)
			if _clear_with(less, best, fast, _lean) >= all:
				_lift = less
		elif _lean != Vector2.ZERO:                            # (and back as soon as that is clear too)
			var less := _lean * 0.8 if _lean.length() > 0.05 else Vector2.ZERO
			if _clear_with(_lift, best, fast, less) >= all:
				_lean = less
	_moves(_k, _at + Vector3(0, float(c.up), 0), best, _lift, fast, dt, _lean)
	var off := Vector2.ZERO                                    # near a wall already: gently away from it
	if R.tight(_eye(_k), 0.3, float(c.wall)):
		var e := R.open_by(_k[0], _k[2], _k[4], _k[6], 0.35, float(c.wall) + 0.1)
		off = Vector2(clampf(e[0] - _k[4], -0.3, 0.0), clampf(e[1] - _k[6], -2.0, 2.0))
		var goes: float = best[2] + _lean.y - _k[6]              # (PAIR1: not outwards while it is on its way in, or the other way about: it went so far off its plan that it met the next roof)
		if _lift <= 0.0 and absf(goes) > 0.5 and off.y * goes < 0.0:
			off.y = 0.0
	_push = _push.lerp(off, 1.0 - exp(-dt * fast / float(c.wall_s)))
	_k[4] += _push.x * dt * fast / float(c.wall_s)
	_k[6] += _push.y * dt * fast / float(c.wall_s)
	_aim = _k[0]
	_aim_v = _k[1]
	_yaw = _k[2]
	_yaw_v = _k[3]
	_pitch = _k[4]
	_pitch_v = _k[5]
	_arm = _k[6]
	_arm_v = _k[7]
	if not _glide.is_empty() and R.inside(_eye([_aim, 0, _yaw, 0, _pitch, 0, _arm]), 0.12):   # (on its way there: the place it goes to is in the open as well)
		var e := R.open_by(_aim, _yaw, _pitch, _arm, 0.15)
		_pitch = e[0]
		_arm = e[1]
		_pitch_v = 0.0
		_arm_v = 0.0
	var aim := _aim
	var yaw := _yaw
	var pitch := _pitch
	var arm := _arm
	if not _glide.is_empty():
		_glide.t += dt
		var u := clampf(float(_glide.t) / float(_glide.s), 0.0, 1.0)
		u = u * u * u * (u * (u * 6.0 - 15.0) + 10.0)            # (it comes to rest softly)
		aim = (_glide.aim as Vector3).lerp(aim, u)
		yaw = float(_glide.yaw) + wrapf(yaw - float(_glide.yaw), -PI, PI) * u
		pitch = maxf(deg_to_rad(-85.0), lerpf(float(_glide.pitch), pitch, u) - sin(u * PI) * deg_to_rad(35.0) * float(_glide.lift))
		arm = exp(lerpf(log(maxf(1.0, float(_glide.dist))), log(arm), u)) * (1.0 + sin(u * PI) * 1.2 * float(_glide.lift))
		if float(_glide.t) >= float(_glide.s):
			_glide = {}
	var eye := aim + Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Vector3(0, 0, arm)
	if R.inside(eye, 0.1):                                    # the last word: never in a wall, a roof or a hill
		var e := R.open_by(aim, yaw, pitch, arm, 0.12)
		pitch = e[0]
		arm = e[1]
		if _glide.is_empty():
			_arm_v = 0.0 if absf(_arm - arm) > 0.01 else _arm_v
			_pitch_v = 0.0 if absf(_pitch - pitch) > 0.001 else _pitch_v
			_arm = arm
			_pitch = pitch
	_cam.cur_target = aim
	_cam.cur_yaw = yaw
	_cam.cur_pitch = pitch
	_cam.cur_dist = arm
	_cam.target = aim
	_cam.yaw = yaw
	_cam.pitch = pitch
	_cam.dist = arm
	_put = [aim, yaw, pitch, arm]
	_cam._preset_view = true
	_cam._place()


## Towards a goal without a jerk at either end: [where, how fast].
static func _damp(x: float, goal: float, v: float, secs: float, dt: float, most := INF) -> Array:
	var w := 2.0 / maxf(0.01, secs)
	var e := 1.0 / (1.0 + w * dt + 0.48 * w * w * dt * dt + 0.235 * w * w * w * dt * dt * dt)
	var by := clampf(x - goal, -most * secs, most * secs)
	var t := (v + w * by) * dt
	return [(x - by) + (by + t) * e, (v - w * t) * e]


static func _damp3(x: Vector3, goal: Vector3, v: Vector3, secs: float, dt: float) -> Array:
	var w := 2.0 / maxf(0.01, secs)
	var e := 1.0 / (1.0 + w * dt + 0.48 * w * w * dt * dt + 0.235 * w * w * w * dt * dt * dt)
	var by := x - goal
	var t := (v + by * w) * dt
	return [goal + (by + t) * e, (v - t * w) * e]


# ---------------------------------------------------------------- the words

func _tell(was: Dictionary) -> void:
	var key := [state.does, state.words, int(LiveFish.towns.get(who.tid, {}).get("day", Records.today))]
	_rows_in -= 0.2
	if key == _rows_for:
		if _rows_in <= 0.0:                                     # (now and then: something of theirs may have ended since)
			_rows_in = 1.0
			var r := OneDay.so_far(f, who, f.live_hour())
			if r != rows:
				rows = r
				_draw_words()
		return
	if was.get("over", false) and not state.over and was.does == "home":   # out of the door again: who it was
		_first = true
	_rows_for = key
	_rows_in = 0.0
	var text := OneDay.line(f, who, state, _first)
	_first = false
	rows = OneDay.so_far(f, who, f.live_hour())
	if text != said:
		said = text
		_fade = 0.0
	_draw_words()


func _draw_words() -> void:
	if f.game_ui == null:
		return
	if _box == null or not is_instance_valid(_box):
		_make()
	_line.text = said
	_line.modulate.a = _fade
	for ch in _list.get_children():
		_list.remove_child(ch)
		ch.queue_free()
	var most := int(OneDay.cfg.rows_most)
	for r in rows.slice(maxi(0, rows.size() - most)):
		var h := fposmod(float(r[0]) + 0.0001, 24.0)
		var l := _label("%02d:%02d   %s" % [int(h), int(fmod(h, 1.0) * 60.0), r[1]], int(OneDay.cfg.line.row), GameUI.col("text").darkened(0.12))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT        # (the hours under each other)
		_list.add_child(l)
	_list.visible = not rows.is_empty()
	_box.visible = true
	_box.reset_size()


func _label(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("shadow_offset_y", 1)
	return l


var _font: SystemFont

func _make() -> void:
	var L: Dictionary = OneDay.cfg.line
	_font = SystemFont.new()
	_font.font_names = PackedStringArray(str(L.font).split(", "))
	_box = PanelContainer.new()
	_box.name = "OneDayLine"
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.anchor_left = 0.5
	_box.anchor_right = 0.5
	_box.anchor_top = 1.0
	_box.anchor_bottom = 1.0
	_box.offset_top = -float(L.over)
	_box.offset_bottom = -float(L.over)
	_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.06, 0.05, float(L.dark))
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 8
	sb.content_margin_bottom = 9
	_box.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 6)
	_box.add_child(v)
	_list = VBoxContainer.new()
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.add_theme_constant_override("separation", 1)
	_list.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(_list)
	_line = _label("", int(L.text), GameUI.col("text"))
	_line.name = "Line"
	v.add_child(_line)
	f.game_ui.add_child(_box)
	f.game_ui.move_child(_box, 0)                              # (under every card and window)
