class_name SailingBoat
extends RefCounted
## T2: draws a tartana or leudo (SAIL1: and the sailing gozzo) under sail: hands the numbers of scripts/sailing.gd (the rules) to the graphics card (big_rig.gdshader the sail
## and ropes, big_hull.gdshader the rudder and tiller) and puts the two men aboard (kit/props/bigboats/crew_play.gd). One for each boat, kept
## on it as the meta "sailing"; plot_field calls go() each frame, after it has moved the boat. Only a few numbers a boat and frame; a boat out
## of the picture costs a look at where it is, and is as it must be when it comes back. Nobody is aboard a boat that lies tied up.
## The men are the same two for every boat for now; T3 says who they are.

const CrewPlay := preload("res://kit/props/bigboats/crew_play.gd")
const MARGIN := 34.0                   # metres outside the picture a boat may be and still be worked on: its sail and its shadow reach in

static var all := false                # work on every boat, seen or not (tests/qa/sailing.gd --list)
static var _files := []
static var _held := []
static var clock := 0.0                # real seconds, standing still while the game is paused

var stays := false                      # Y2: tied up at a quay, its crew still aboard
var boat: Node3D
var rule: Sailing
var hull: MeshInstance3D
var rig: MeshInstance3D
var helmsman: MeshInstance3D
var hand: MeshInstance3D               # the man at the ropes
var play: RefCounted                   # what he is doing (CrewPlay)
var leg := []                          # the leg it is on, and when on it the sail may go up and must be in (plot_field keeps them here)
var marks := Vector2.ZERO
var leaned := 0.0
var net: TarNet                         # T3-net: a fishing tartana's net: its hours, and what draws it (field_harbour.gd _tar_works)
var _net_show: TarShow
var catch := [0, 0]                     # T3-net: how many fish and how many tuna this trip brings (field_harbour.gd _show_catch)
var children := []                      # T3-net: the two children of the two families aboard a fishing tartana
var _fishes := false                    # whose boat it is: a fishing house's
var _far := INF                         # T3-net: metres from the eye when it was last worked on
var _gear := Vector2.ZERO               # are its real net, its real poles drawn (and not the painted ones)
var _lay := -1                          # how its net lies on the deck: 0 painted, 1 before a cast, 2 after one
var _helm := 1.0                        # how much of the rudder's angle the tiller shows: none while nobody holds it
var _works := false                     # the two men are at the net now (TarShow draws them)
var small := false                      # SAIL1: a sailing gozzo: its yard stays up, only the sail is rolled up and out
var crewed := true                     # is there a place for the men on this kind of boat (crew.res); the sailing gozzo (T4) can sail without
var _own := 0.0
var _seen := 1.0                        # Y8: how much of its people is there (StepAshore.aboard)
var _wait := 0                          # frames, seconds and seconds of the game's day it has let go by (far from the eye)
var _side := 99                         # the side of the picture it is beyond (99 = it is in the picture)
var _wait_real := 0.0
var _wait_game := 0.0
var _who := 0
var _run := 0.0                        # metres of rope that have gone through his hands
var _pulled := 0.0
var _doing := ""
var _sail := Vector4(-9, 0, 0, 0)      # what the graphics card has now
var _trim := Vector4(-9, 0, 0, 0)
var _tiller := 99.0
var _rope := -9.0


## Does this boat set its sail and take it in? The new tartana and leudo, and since SAIL1 the new sailing gozzo.
static func can(node: Node3D) -> bool:
	return node.has_meta(&"big_boat") or node.has_meta(&"sail_gozzo") and SailPace.on()


## The sailing of this boat; null for one that has no such sail. key: whose boat it is (it picks the men's clothes).
static func of(node: Node3D, key: String) -> SailingBoat:
	if not can(node):
		return null
	if node.has_meta("sailing"):
		return node.get_meta("sailing")
	var b := SailingBoat.new()
	b.boat = node
	b._who = hash(key)
	var kind := str(node.get_meta("big_boat", "gozzo"))
	b._fishes = key.begins_with("fish:") and kind == "tartana"
	b._own = float(posmod(b._who, 997)) / 997.0
	b.rule = Sailing.new(kind, b._own)
	b.small = kind == "gozzo"
	b.crewed = not b.small                                   # (nobody is aboard the sailing gozzo, as before)
	b.hull = node.get_node("Boat/Fittings" if b.small else "Boat/Hull")   # what its rudder is a part of
	b.rig = node.get_node("Boat/Rig")
	node.set_meta("sailing", b)
	if not b.small and _files.is_empty() and CrewPlay.data.is_empty():
		_files = [CrewPlay.FILE, "res://kit/people/man_c.webp", "res://kit/people/man_n.webp"]
		for p: String in _files:
			ResourceLoader.load_threaded_request(p)
	return b


## The men's file is a tenth of a second's reading: it is read beside the game as soon as there is a boat, long before one sails. Is it in?
static func _read() -> bool:
	if _held.size() == _files.size():
		return true
	for p: String in _files:
		if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
	for p: String in _files:
		_held.append(ResourceLoader.load_threaded_get(p))
	return true


## Nothing to do for it now? It is out of the picture, or it lies tied up with all put away.
func rests(at: Vector3, tied: bool, planes: Array) -> bool:
	if all:
		return false
	if tied and rule.settled and rule.seen and rule._at == Vector2(at.x, at.z):
		return true
	if _side < planes.size() and (planes[_side] as Plane).distance_to(at) > MARGIN:   # still beyond the same side of the picture
		return true
	for i in planes.size():
		if (planes[i] as Plane).distance_to(at) > MARGIN:
			_side = i
			rule.away()
			_wait_real = 0.0
			_wait_game = 0.0
			return true
	_side = 99
	return false


## And from further off (sailing.often) one frame in three is enough: what flutters goes on by itself on the graphics card. The time that goes by
## is kept for work(). T2, 25 Dec: asked before anything else about the boat's way is worked out.
func waits(at: Vector3, game: float, real: float, eye: Vector3) -> bool:
	_wait += 1
	_wait_real += real
	_wait_game += game
	return _wait < 3 and rule.seen and not all and at.distance_to(eye) > float(Sailing.cfg().often)


## One frame, all in one (the game asks rests() and waits() itself, and only then works out where in its leg the boat is: field_harbour.gd _under_sail).
func go(t: Transform3D, W: Dictionary, game: float, real: float, fast: float, eye: Vector3, planes: Array) -> float:
	if rests(t.origin, bool(W.get("tied", false)), planes) or waits(t.origin, game, real, eye):
		return deg_to_rad(-rule.lean)
	return work(t, W, fast, eye)


## t: where the boat is, as moved, before the sea lifts it. W: Sailing.stand(). fast: Sailing.go(). eye: the camera's place. Gives back how far
## the boat leans, in radians for the sea (Sea.set_float_lean).
func work(t: Transform3D, W: Dictionary, fast: float, eye: Vector3) -> float:
	var first := not rule.seen
	var far := t.origin.distance_to(eye)
	var real := _wait_real
	var game := _wait_game
	_wait = 0
	_wait_real = 0.0
	_wait_game = 0.0
	_far = far
	_helm = move_toward(_helm, 0.0 if _works else 1.0, real / 0.8)
	W["sits"] = crewed and CrewPlay.data.size() > 0 and CrewPlay.can_sit(rule.kind)
	rule.go(Vector2(t.origin.x, t.origin.z), t.basis.get_euler().y, W, game, real, fast, clock)
	_crew(real, first, far)
	_show(far)
	return deg_to_rad(-rule.lean)                             # (a boat's z axis turned to the left lifts its port side)


## The men: aboard while the boat is not tied up, each at his work. A faster game does not make them faster.
func _crew(real: float, first: bool, far: float) -> void:
	if _works and helmsman == null and crewed and _read():     # T3-net, try 2: first seen while the net is worked: its people are made all the same, or the children were missing
		crewed = CrewPlay.crew().boats.has(rule.kind)
		if crewed:
			_board(float(Sailing.cfg().crew.seen))
	for c: MeshInstance3D in children:                          # T3-net: they come and go with the men
		c.visible = rule.aboard and TarNet.on()
	if not rule.aboard or _works:
		if helmsman != null and helmsman.visible:
			helmsman.visible = false
			hand.visible = false
		return
	var seen := float(Sailing.cfg().crew.seen)
	if far > seen + 20.0 and not all:
		return                                                  # (not drawn from so far: Godot leaves them out)
	if not crewed:
		return
	if helmsman == null:
		if not _read():
			return
		crewed = CrewPlay.crew().boats.has(rule.kind)
		if not crewed:
			return
		_board(seen)
		first = true
	if not helmsman.visible:
		helmsman.visible = true
		hand.visible = true
	if first:                                                 # as he would be by now
		play = CrewPlay.new(rule.kind, _own * 6.0)
		if rule.task in ["haul", "gather", "sit"]:
			play.doing = rule.task
			play.t = 0.0
		_doing = play.doing
		_pulled = play.pulled()
	play.goal = "rest" if net != null and net.soon else rule.task       # (he gets up before they come to their ground)
	if real > 0.0:
		play.go(minf(real, 0.5))
	var p: float = play.pulled()
	if play.doing == _doing and p >= _pulled:
		_run += p - _pulled
	elif play.doing in ["to_haul", "haul", "from_haul", "to_gather", "gather", "from_gather"]:
		_run += maxf(p, 0.0)
	_doing = play.doing
	_pulled = p
	if real > 0.0 or first:
		play.show(hand)
		CrewPlay.steer(helmsman, rule.tiller * _helm, clock + _own * 19.0)


func _board(seen: float) -> void:
	var L := float(Sailing.cfg().crew.lighter)
	helmsman = CrewPlay.man(_clothes(_who))
	hand = CrewPlay.man(_clothes(_who + 1))
	helmsman.name = "Helmsman"
	hand.name = "RopeMan"
	for e in [[helmsman, "tiller"], [hand, "rope"]]:
		var m: MeshInstance3D = e[0]
		m.set_meta("not_hull", true)
		m.lod_bias = L
		m.visibility_range_end = seen
		m.transform = CrewPlay.station(rule.kind, e[1])
		boat.add_child(m)
	play = CrewPlay.new(rule.kind, _own * 6.0)
	if not _fishes or not TarNet.on():
		_tell_seen()
		return
	GozzoNew.ready()                                            # T3-net: the gozzo's sitting child, once on the hatch and once on the stern bench
	TarNet.ready()
	for i in 2:
		var S: Array = TarNet.cfg.children.seats[i]
		var c := GozzoNew._mesh(boat, "Child%d" % i, GozzoNew.parts.child, L)
		c.set_meta("not_hull", true)
		c.visibility_range_end = seen
		c.set_instance_shader_parameter("pick", _clothes(_who + 2 + i))
		var turn := Basis(Vector3.UP, deg_to_rad(float(S[3])))
		c.transform = Transform3D(turn, Vector3(S[0], S[1], S[2]) - turn * Vector3(TarNet.cfg.children.sits[0], TarNet.cfg.children.sits[1], TarNet.cfg.children.sits[2]))
		c.visible = rule.aboard
		children.append(c)
	_tell_seen()


## Y8: how much of its people is to be seen: they fade out as they step ashore and in as they come aboard.
func fade(much: float) -> void:
	if much != _seen:
		_seen = much
		_tell_seen()


func _tell_seen() -> void:
	for mi: MeshInstance3D in [helmsman, hand] + children:
		if mi != null:
			mi.set_instance_shader_parameter(&"seen", _seen * (_at_post if mi == hand else 1.0))


## A fishing tartana: how much of the man at the ropes is there; the rest of him tosses the rope at the bow (scripts/big_toss.gd). The boats with a hoist show do this in hoist_show.gd.
var _at_post := 1.0
func away(much: float) -> void:
	if much != _at_post and _fishes:
		_at_post = much
		_tell_seen()


## T3-net: the two families of a fishing tartana, [{"man", "child": their clothes}, ..]: the man at the tiller with one child, the man at the ropes with the other.
static func families(key: String) -> Array:
	var who := hash(key)
	return [{"man": _clothes(who), "child": _clothes(who + 2)}, {"man": _clothes(who + 1), "child": _clothes(who + 3)}]


## T3-net: one frame of its net, after the boat has been moved. seen: is it in the picture.
func fish(seen: bool) -> void:
	var up := net != null and net.away() and TarNet.on()
	var near := net != null and TarNet.on() and _far < float(TarNet.cfg.look.near)      # the net lies on the deck between two casts
	if (up or near) and not seen and _net_show == null:
		return
	if (up or near) and _net_show == null:
		if not _read():
			return
		_net_show = TarShow.new(boat, [_clothes(_who), _clothes(_who + 1)])
	var at_work := up and net.busy()
	var gear := Vector2(1.0 if at_work or near else 0.0, 1.0 if at_work else 0.0)      # the net and the poles painted on the deck go away
	if gear != _gear:
		_gear = gear
		var m = hull.get_instance_shader_parameter(&"moves")
		var v: Vector4 = m if m is Vector4 else Vector4.ZERO
		hull.set_instance_shader_parameter(&"moves", Vector4(v.x, v.y, gear.x, gear.y))
	if _net_show == null:
		return
	if up != _works:
		_works = up
		_lay = -1
		if up:
			_net_show.leave(helmsman, hand)
			if helmsman != null:
				helmsman.visible = false
				hand.visible = false
		elif helmsman != null and rule.aboard:                         # back at tiller and ropes
			helmsman.visible = true
			hand.visible = true
			play = CrewPlay.new(rule.kind)
			_doing = play.doing
			play.show(hand)
			CrewPlay.steer(helmsman, 0.0, 0.0, 0.0)
	if seen or not up:
		_net_show.catch.own = net.own if net != null else 0.5
		_net_show.catch.show(net.now() if net != null and TarNet.on() else TarNet.NONE, catch[0], catch[1], net.in_crates() if net != null else 1.0, at_work)
	if up:
		if seen:
			_net_show.far = _far
			_net_show.show(net.at, net.cut, net.cut_from)
	else:
		var lay := 0 if not near else 2 if net.hauled else 1
		if lay != _lay:
			_lay = lay
			_net_show.rest(near, net.hauled)


## T3-net: once the sea has lifted the boats: how the water lies where the net is.
func ride(sea: Sea) -> void:
	if _works and net.busy() and _net_show != null:
		_net_show.ride(sea)


static func _clothes(who: int) -> Vector3:
	Rowing.ready()
	return GozzoNew.clothes(who)


## What changed goes to the graphics card.
func _show(far: float) -> void:
	var r := rule
	var still := far > float(Sailing.cfg().crew.far)          # from so far nobody sees a sail breathe
	var a := Vector4(r.open, r.side, r.full, 0.0 if still else r.flutter)
	var b := Vector4(1.0 if small else r.yard, r.sheet, r.jib, _own)
	var least := 0.02 if still else 0.0004
	if absf(a.x - _sail.x) + absf(a.y - _sail.y) + absf(a.z - _sail.z) + absf(a.w - _sail.w) > least:
		_sail = a
		rig.set_instance_shader_parameter(&"sail", a)
	if absf(b.x - _trim.x) + absf(b.y - _trim.y) + absf(b.z - _trim.z) > least:
		_trim = b
		rig.set_instance_shader_parameter(&"trim", b)
	if absf(_run - _rope) > 0.002:
		_rope = _run
		rig.set_instance_shader_parameter(&"pulled", fposmod(_run, 2.0))
	var tiller := r.tiller * _helm
	if absf(tiller - _tiller) > 0.05 or (tiller == 0.0 and _tiller != 0.0):
		_tiller = tiller
		var m = hull.get_instance_shader_parameter(&"moves")
		var v: Vector4 = m if m is Vector4 else Vector4.ZERO     # (T3's own numbers for hatch, nets and poles stay)
		v.x = deg_to_rad(_tiller)
		hull.set_instance_shader_parameter(&"moves", v)
	var state := "berth" if r.open <= 0.0 and r.yard <= 0.0 else "sea"
	if str(boat.get_meta(&"sail_state", "")) != state:
		boat.set_meta(&"sail_state", state)


## The same sail and the same men in a boat that was drawn again while it was out.
func take_over(was: SailingBoat) -> void:
	if was.net != null:                                        # T3-net
		net = TarNet.new()
		net.take_over(was.net)
	rule.take_over(was.rule)
	_own = was._own
	_who = was._who
	_run = was._run
	if was.play != null:
		if helmsman == null:
			_board(float(Sailing.cfg().crew.seen))
		for k in ["goal", "doing", "t", "_from", "_from_part", "_fade"]:
			play.set(k, was.play.get(k))
		helmsman.visible = rule.aboard
		hand.visible = rule.aboard
		_doing = was._doing
		_pulled = was._pulled
		play.show(hand)
		CrewPlay.steer(helmsman, rule.tiller * _helm, clock + _own * 19.0)
	_show(0.0)


## Somebody aboard? For the checks.
func men() -> int:
	return 2 if _works else int(helmsman != null and helmsman.visible) + int(hand != null and hand.visible)
