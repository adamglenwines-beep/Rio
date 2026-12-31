extends RefCounted
## ST2 (29 Dec 2026): choosing the shape of stairs. Rules only; the small pictures beside the stairs are scripts/stair_buttons.gd, the shapes scripts/stair_shape.gd. StairsTool.plan is the
## one there is.
##
## He clicks at an edge: the green stairs stay there, with the shapes beside them. Another shape: the green changes at once. The hammer, or a second click on the green, builds them.
## A click on stairs of his that stand opens the same, with the shape they have; what he picks is built like new stairs while the old ones serve, and the bin takes them away.
## What he picked last is what he gets at the next edge, where it has room; before he has picked anything it is what the game picks by itself.

const Own := preload("res://scripts/own_stairs.gd")
const Shape := preload("res://scripts/stair_shape.gd")
const Works := preload("res://scripts/step_works.gd")
const Buttons := preload("res://scripts/stair_buttons.gd")
const Extras := preload("res://scripts/stair_extras.gd")
const PANEL := "StairsPanel"

var t                                      # the tool (StairsTool)
var pick := {"go": "", "wide": "normal", "sides": "open", "steep": "usual", "with": ""}      # what he picked last; go "" = none yet
var now := {}                              # what is open: {"kind": "new" / "own" / "works", "E": the edge, "F": the flight as it is seen, "sh": its shape, "m": the mark (own, works), "w"}
var want := ""                             # ST4: what he wants on the open stairs, also what has no room in the shape they have now
var skip := []                             # the heads of the flight that is being changed: it is not in its own way
var fits := {}                             # "go left", "wide grand" ... -> "" (it fits) or the word why not; for what is open now
var _fits_for := 0
var refused := [Vector2.INF, "", ""]       # TERR1: the last click for which there was no room: [its spot, why, what was said]; said on while the pointer stays there
var _along := []                           # TERR1: why none has room along the terrace's wall: [to the left, to the right]


## What is said of a flight that has no room here, after a click that found none beside it either.
func still(F: Dictionary) -> String:
	return str(refused[2]) if F.has("why") and str(F.why) == refused[1] and (F.get("top", Vector2.ZERO) as Vector2).distance_to(refused[0]) < 1.0 else ""


func _init(tool) -> void:
	t = tool


func open() -> bool:
	return not now.is_empty() and t.on


## Has he picked nothing yet that the game would not pick by itself?
func auto() -> bool:
	return pick.go == "" and Shape.alike(pick.merged({"go": "straight"}, true), Shape.usual())


## The shapes tried at an edge, the best first.
func wants() -> Array:
	var out := []
	var gos: Array = ["straight", "left", "right"]
	if pick.go != "":
		gos.push_front(pick.go)
	for wide in ([pick.wide, "normal"] if pick.wide != "normal" else ["normal"]):
		for go in gos:
			var sh: Dictionary = Shape.full(pick.merged({"go": go, "wide": wide}, true))
			if not out.has(sh):
				out.append(sh)
	return out


static func shape_at(F: Dictionary) -> Dictionary:
	var sh: Dictionary = F.get("shape", F.get("look", Shape.usual())).duplicate()
	sh.erase("n1")
	sh.erase("arch_at")
	return Shape.full(sh)


# ------------------------------------------------------------------ clicks

## A click on the ground (F = what lies under the pointer, as StairsTool.look gives it).
func click(F: Dictionary) -> void:
	if open() and now.kind == "new" and on_plan():
		build()
		return
	if F.is_empty():
		var was := open()
		close()
		if not was:
			t._say(Own.words("none"))
	elif F.has("own"):
		begin_own(F)
	elif F.has("why") and str(F.why) != "stone":
		var other := _other(F)
		if other.is_empty():
			close()
			var no: String = t.say(F) if _along.is_empty() else _no_way()
			refused = [F.get("top", Vector2.INF), str(F.why), no]
			t._say(no)
		else:
			begin(other)
	else:
		begin(F)


## Is the pointer on the green stairs?
func on_plan() -> bool:
	var F: Dictionary = now.F
	return F.has("n") and Shape.parts(F).any(func(p):
		var q := Shape.strip(p, 0.15)
		return [p.y, p.low].any(func(y): return Geometry2D.is_point_in_polygon(t._on_y(y), q)))


## Where the usual shapes have no room: one that has. (Only asked at a click.)
func _other(F: Dictionary) -> Dictionary:
	_along = []
	var wall: bool = F.has("edge") and F.edge.on == "terrace"
	if not F.has("edge") or not str(F.why) in ["deep", "sea", "hill", "building", "plot", "road", "steps", "door", "bend"] + (["ramp", "way"] if wall else []):
		return {}
	_look()
	if wall:                                                       # TERR1 (Adam, 31 Dec 2026): first those that go down along the wall, to the left or the right, there or a little further along
		for two in [["left", "right"], ["u_left", "u_right"]]:
			for by: float in Own.cfg.along_wall.slide:
				for go: String in two:
					var G: Dictionary = t._flight(F.edge, by, 0, Shape.full(pick.merged({"go": go, "wide": "normal"}, true)))
					if not G.is_empty() and str(G.get("why", "stone")) == "stone":
						_done()
						return G
					if by == 0.0 and not go.begins_with("u_"):
						_along.append(str(G.get("why", "bend")))
	for steep: String in [str(pick.steep)] + Shape.STEEP.filter(func(k): return k != str(pick.steep)):      # (ST4: steeper or gentler ones only where none so steep as his last fit)
		for go: String in Shape.GO:
			var G: Dictionary = t._flight(F.edge, 0.0, 0, Shape.full(pick.merged({"go": go, "wide": "normal", "steep": steep}, true)))
			if not G.is_empty() and str(G.get("why", "stone")) == "stone":
				_done()
				return G
	_done()
	return {}


## Why no stairs go down along the terrace's wall either, to the left and to the right.
func _no_way() -> String:
	var A: Dictionary = Own.cfg.along_wall
	var why := _along.map(func(k):
		var w := Own.words(k)
		return w.left(1).to_lower() + w.substr(1))
	return str(A.one) % why[0] if why[0] == why[1] else str(A.two) % why


func begin(F: Dictionary) -> void:
	skip = []
	now = {"kind": "new", "E": F.edge, "F": F, "sh": shape_at(F), "m": {}}
	want = str(pick["with"])
	t.f.note = ""
	_show()


func begin_own(F: Dictionary) -> void:
	skip = []
	now = {"kind": "works" if F.has("works") else "own", "E": {}, "F": F, "sh": t.shape_of(F.own), "m": F.own, "w": F.get("works", {})}
	if now.kind == "own":
		want = str(now.sh.get("with", ""))
		now.w = Works.of_mark(F.own)                                 # (being changed, or made into a ramp: it can only be taken away, or that be stopped)
		if not now.w.is_empty():
			now.kind = "works"
		now.E = t.edge_of(F.own)
		if now.E.is_empty():
			now.kind = "works"
		elif now.E.on in ["pad", "quay"]:
			now.E["n"] = t._rec().number(now.E.of.at)
	if now.kind == "own":
		skip = [F.top]
		for p in Shape.parts(F):
			skip.append(p.top)
	_show()


## Is this picture the one that is picked?
func picked(what: String, k: String) -> bool:
	return Extras.has(str(now.sh.get("with", "")), k) if what == "with" else str(now.sh[what]) == k


## Another shape, width or side, or (ST4) something on them, put there or taken away.
func choose(what: String, k: String) -> void:
	if not open() or now.kind == "works":
		return
	var sh: Dictionary = now.sh.duplicate()
	sh.erase("n1")
	sh.erase("arch_at")
	if what == "with":                                             # ST4: on or off; what he wants stays wanted while a shape has no room for it
		want = Extras.put(want, k, not Extras.has(str(sh.get("with", "")), k))
		k = want
	else:
		sh["with"] = want
	sh[what] = k
	var F := _fit(sh)
	if F.is_empty() or str(F.get("why", "stone")) != "stone":
		t._say(Own.words(str(F.get("why", "deep"))) if str(F.get("why", "")) != "stone" else t.say(F))
		return
	if what != "with":                                             # (ST4: the next stairs begin bare again)
		pick[what] = k
	sh["with"] = str((F.get("shape", {}) as Dictionary).get("with", ""))      # (what has room)
	now.sh = sh
	now.F = F if now.kind != "own" or not same(sh) else _standing()
	_show()


func _standing() -> Dictionary:
	for F in t.standing():
		if is_same(F.own, now.m):
			return F
	return now.F


## Is this the shape the open stairs have already?
func same(sh: Dictionary) -> bool:
	var was: Dictionary = t.shape_of(now.m)
	return Shape.alike(sh, was)


func changed() -> bool:
	return open() and now.kind == "own" and not same(now.sh)


func build() -> void:
	if not open():
		return
	var F: Dictionary = now.F
	if now.kind == "own":
		if changed() and price() <= stock():
			var m: Dictionary = now.m
			close()
			t.change(m, F)
			_after()
		return
	if now.kind != "new":
		return
	F = _fit(now.sh)                                               # (looked at once more: the town may have built there meanwhile)
	if F.is_empty() or F.has("why"):
		t._say(t.say(F))
		return
	close()
	t.build(F)
	_after()


func bin() -> void:
	if not open() or now.kind == "new":
		close()
		return
	var m: Dictionary = now.m
	var w: Dictionary = now.w
	close()
	if not w.is_empty() and w.what == "stairs" and w.has("own"):
		t.stop_change(w)
	else:
		t.remove(m)
	_after()


## What it costs now; less than nothing = so much comes back.
func price() -> int:
	if now.kind != "own":
		return int(now.F.get("stone", 0))
	var more := int(now.F.get("stone", 0)) - int(now.m.stone)
	return more if more >= 0 else -roundi(-more * float(Own.cfg.back))


func stock() -> int:
	return int(Towns.book(int(now.m.town if now.kind == "own" else now.F.get("town", 0))).stock.get("stone", 0))


## Esc, another tool, a click elsewhere. True = there was something to close.
func closes() -> bool:
	if now.is_empty():
		return false
	close()
	_after()
	return true


func close() -> void:
	now = {}
	skip = []
	fits = {}
	if t.f.game_ui:
		var old: Node = t.f.game_ui.get_node_or_null(PANEL)
		if old != null:
			t.f.game_ui.remove_child(old)
			old.queue_free()


func clear() -> void:
	close()
	pick = {"go": "", "wide": "normal", "sides": "open", "steep": "usual", "with": ""}
	want = ""
	refused = [Vector2.INF, "", ""]


func _after() -> void:
	t._ghost_for = 0
	t._shown = "?"
	t.f._draw_preview()


func _show() -> void:
	fits = {}
	_after()
	if t.f.game_ui:
		Buttons.put(self)


# ------------------------------------------------------------------ what fits

func _look() -> void:
	t._rec_kept = t.f.meets()
	t._began = Time.get_ticks_usec()


func _done() -> void:
	t._rec_kept = null


## The open stairs in another shape, at their place or a little beside it.
func _fit(sh: Dictionary) -> Dictionary:
	_look()
	var was: float = t.patience_ms
	t.patience_ms = float(Own.cfg.patience_click)
	var F: Dictionary = t._best(now.E, sh)
	t.patience_ms = was
	_done()
	if F.has("n"):
		F["stone"] = Own.stone_for(int(F.n), float(Shape.cfg().wide[sh.wide])) + Extras.stone(F.get("shape", {}))
	if now.kind == "own" and str(F.get("why", "")) == "stone":
		F.erase("why")
	return F


## One of the pictures that is not known yet is worked out: asked once in each picture of the game, so that nobody waits. True = all are known.
func step() -> bool:
	if not open() or now.kind == "works":
		return true
	var key := hash([Ramps.version, Works.version, t.f.services.size(), t.f._standing_no, Terraces.version])
	if key != _fits_for:
		_fits_for = key
		fits = {}
		if _ground_moved():
			return true
	if not fits.has("with arch"):                                  # ST4: all four at once
		var _fn := FreezeLog.now()
		_look()
		fits.merge(t.extras_for(now.E, now.sh), true)
		_done()
		FreezeLog.fine("stairs: does a shape fit", _fn)
		return false
	for what: String in ["go", "wide", "steep"]:
		for k: String in {"go": Shape.GO, "wide": Shape.WIDE, "steep": Shape.STEEP}[what]:
			var id := what + " " + k
			if fits.has(id):
				continue
			if str(now.sh[what]) == k:
				fits[id] = ""
				continue
			var sh: Dictionary = now.sh.duplicate()
			sh.erase("n1")
			sh["with"] = ""                                               # (ST4: what stands on them never keeps a shape from fitting)
			sh[what] = k
			var _fn := FreezeLog.now()
			_look()
			t._about = now.E.top
			var F: Dictionary = t._best(now.E, sh)
			_done()
			FreezeLog.fine("stairs: does a shape fit", _fn)
			var why := str(F.get("why", "deep" if F.is_empty() else ""))
			fits[id] = "" if why == "stone" else why
			return false
	return true


## The ground under the open stairs may have changed by itself: the masons raised the terrace they lean on (TH1), or it went, and his stairs with it. They are shown where the edge is now;
## true = there is nothing left to choose for, and it is closed.
func _ground_moved() -> bool:
	var E := {}
	if now.kind == "own":
		if Own.made.any(func(o): return is_same(o, now.m)):
			E = t.edge_of(now.m)
	elif now.E.on in ["lane", "terrace"]:
		E = t._resolve({"on": now.E.on, "at": now.E.top, "in": now.E.way})
	else:
		return false
	if E.is_empty():
		closes()
		return true
	if absf(float(E.y) - float(now.E.y)) < 0.01 and (E.top as Vector2).distance_to(now.E.top) < (0.25 if now.kind == "new" else 0.01):      # (ST3: looked up again, a spot on a bent wall comes out a hand beside: the plan was shut the moment it opened)
		return false
	if now.E.has("n"):
		E["n"] = now.E.n
	now.E = E
	var F := _standing() if now.kind == "own" and same(now.sh) else _fit(now.sh)
	if F.is_empty() or str(F.get("why", "stone")) != "stone":
		if now.kind == "new":
			closes()
			return true
		now.sh = t.shape_of(now.m)
		F = _standing()
	now.F = F
	(func(): if open(): _show()).call_deferred()                    # (its pictures too: another number of steps is another price)
	return false


# ------------------------------------------------------------------ what is seen

## The ground they take, in words, and beside it that of straight ones (ST3).
func ground_words() -> String:
	var W: Dictionary = Shape.cfg().words
	if not now.has("F") or not now.F.has("n"):
		return ""
	var m2 := roundi(Shape.area(now.F))
	var S: Dictionary = t.sizes(str(now.F.own.on if now.F.has("own") else now.F.on), now.sh)
	var straight := int(now.F.n) * float(S.tread) * float(S.half) * 2.0      # (straight ones with as many steps)
	return str(W.ground) % m2 if str(now.sh.go) == "straight" else str(W.ground_two) % [m2, roundi(straight)]


func shown() -> Dictionary:
	return now.F


func colour() -> String:
	if now.kind == "works" or now.kind == "own" and not changed():
		return "own"
	return "ok" if price() <= stock() else "no"


## Will nobody use them? Said only where that is sure: nothing at all stands, lies or grows within reach of their foot, on its level.
func unused() -> bool:
	if not open() or now.kind == "works" or not now.F.has("n"):
		return false
	var f: PlotField = t.f
	var far := float(Shape.cfg().used)
	var foot: Vector2 = Shape.foot(now.F)[0]
	var y := float(now.F.low)
	for h in f.plots.houses + f.services + f._standing:
		if h is Dictionary and ((h.get("m", h.get("at", h.get("c", foot)))) as Vector2).distance_to(foot) < far + 8.0:
			if not (now.E.on in ["pad", "quay"] and h == now.E.get("of")):
				return false
	if not Terraces.walls.filter(func(w): return w != now.E.get("of") and Array(w.line).any(func(p): return (p as Vector2).distance_to(foot) < far)).is_empty():
		return false
	for li in f.plots.lines.size():
		var pts: PackedVector2Array = f.plots.lines[li].pts
		for i in range(0, pts.size(), 2):
			if pts[i].distance_squared_to(foot) < far * far:
				if now.E.on != "lane" or int(now.E.of) != li or li >= f.lane_ys.size() or absf(float(f.lane_ys[li][i]) - y) < 1.5:
					return false
	return true
