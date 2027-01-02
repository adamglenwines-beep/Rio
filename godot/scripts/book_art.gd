extends Node
## BOOK3 (29 Dec 2026): when the town's book gets a drawing, and where the drawings are kept. The town's rare moments, at most a few a year (data/town_book.json, drawing); each year's end the whole town, always
## from the same place. Drawn in good daylight; what happens at night is drawn the next morning, under its own day. Hunger, a family that left, a house taken down: never.
## How: a place is looked for (book_spot.gd, a little in each picture of the game), a small view of its own looks from there once (book_eye.gd), and another processor draws (book_pen.gd). Where nothing is seen well
## another side is tried; if none is good there is no drawing. The game waits for nothing of it.
##
## Kept: each drawing is a small file of its own beside the saved games, user://saves/drawings/<name>.pen, named after what is in it, never changed. The book's line says which one is its own (entry.art; "" = it was
## tried and there is none), so a saved game holds only names, and any number of slots may share a drawing. A file no saved game speaks of any more goes when the game is next opened (tidy). One that is missing or
## broken: there is no drawing, and nothing else.

const Spot := preload("res://scripts/book_spot.gd")
const Eye := preload("res://scripts/book_eye.gd")
const Pen := preload("res://scripts/book_pen.gd")
const DIR := "user://saves/drawings"
const MARK := 1 << 18                       # seen by the player's camera only (WINDOW1)
const NEAR := 1 << 19                       # seen by the small views only: by the window's and by this one's

static var _tidied := false                # (once each time the game is opened)

var f
var state := ""                            # "" nothing to do, "find" a place, "wait" for good light, "take" a look, "draw"
var pace := 0.0                            # the longest part of its work that a picture of the game had to carry, in ms (tests)
var log_ := []                             # what became of each (tests)
var _raws := []                            # what was seen from the places tried so far, when the best of them is to be chosen
var _beat := Timer.new()
var _tid := -1
var _B: Dictionary
var _e: Dictionary
var _S: Dictionary
var _spot
var _spots := []
var _tries := 0
var _vp: SubViewport
var _eye
var _isles := []                            # what isles_near changed for the look
var _since := 0
var _thread: Thread
var _stop := [false]
var _result := [null]
var _not_now := {}                         # (this one waits a beat, others go before it)
var _boat = null
var _boat_at := Vector3.INF


static func C() -> Dictionary:
	TownBook.ready()
	return TownBook.cfg.drawing


func setup(field) -> void:
	f = field
	name = "BookArt"
	set_process(false)
	if not _tidied:
		_tidied = true
		tidy("user://saves", Time.get_unix_time_from_system() - 3600.0)
	if not bool(C().on) or not Eye.can():
		return
	_beat.wait_time = 0.5
	_beat.autostart = true
	_beat.timeout.connect(_look)
	add_child(_beat)
	Eye.prepare()


func _exit_tree() -> void:
	forget()
	Eye.clear()


## Another game, or none: whatever was being drawn is dropped.
func forget() -> void:
	_stop[0] = true
	if _thread != null:
		_thread.wait_to_finish()                               # (it looks at _stop often: some thousandths of a second)
		_thread = null
	_shut_eye()
	_raws = []
	_spot = null
	state = ""
	set_process(false)


# ---------------------------------------------------------------- what is to be drawn

## Half a second has passed.
func _look() -> void:
	if state == "" and all_up(f):
		var W := next_one(Records.today, _not_now)
		_not_now = {}
		if W.is_empty():
			return
		if not _begin(W):
			_none("it is not there")
	elif state == "wait" and good_now(f) and all_up(f) and (f.terrace_view == null or isles_free(f.terrace_view.main)):
		if shows(_e) == "boat" and not _still_there():
			_wait_for_boat()
		else:
			_take()


## The next line of a book that is to have a drawing: {"tid", "e"}, {} = none. Of the lines of the last weeks the rarest first.
static func next_one(today: int, but := {}) -> Dictionary:
	if not TownBook.on():
		return {}
	var best := {}
	var rank := 999
	for tid in TownBook.books:
		var E := TownBook.entries(tid)
		var i := E.size() - 1
		while i >= 0 and int(E[i].week) >= today - int(C().weeks):
			var e: Dictionary = E[i]
			i -= 1
			if e.has("art") or is_same(e, but):
				continue
			var r := _rank(e)
			if r < rank and has_room(E, e):
				rank = r
				best = {"tid": int(tid), "e": e}
	return best


## What a line would show ("" = it gets no drawing).
static func shows(e: Dictionary) -> String:
	var how := str(C().kinds.get(str(e.kind), ""))
	if str(e.kind) == "number":                                # (which number: the line says it in words)
		for n in C().numbers:
			if str(e.text).begins_with(str(TownBook.cfg.numbers[n])):
				return "town"
		return ""
	return how


static func _rank(e: Dictionary) -> int:
	return (C().kinds as Dictionary).keys().find(str(e.kind)) if shows(e) != "" else 999


## Is there still room for it in its year? The year's end always has its drawing; the common things leave the last places to the rare ones.
static func has_room(E: Array, e: Dictionary) -> bool:
	if str(e.kind) == "year":
		return true
	var y := TownBook.year_of(e)
	var n := 0
	for o in E:
		if str(o.get("art", "")) != "" and str(o.kind) != "year" and TownBook.year_of(o) == y:
			n += 1
	return n < int(C().a_year) - (int(C().left_for_rare) if str(e.kind) in C().common else 0)


## Does everything stand as it is to be? (After a town is opened, and after a change, the walls, the roofs and the gardens are put up a little in each picture.)
static func all_up(f) -> bool:
	return f._steps.is_empty() and (f.terrace_view == null or not f.terrace_view.busy())


## Would somebody draw now? In daylight, while the town is shown as it is and nobody holds a tool over it.
static func good_now(f) -> bool:
	var h := DayLength.light(f.live_hour())                    # (WINTER1: never in the dark)
	return h >= float(C().hours[0]) and h <= float(C().hours[1]) and f.view == "houses" and str(f.tool) == "select" or bool(C().get("any_time", false))


func _begin(W: Dictionary) -> bool:
	_tid = W.tid
	_B = TownBook.books[_tid]
	_e = W.e
	_spots = []
	_raws = []
	_tries = 0
	var how := shows(_e)
	match how:
		"town":
			_S = Spot.town(f, _tid)
		"new_town":
			_S = Spot.town(f, int(str(_e.what).get_slice(":", 1)))
		"well":
			_S = Spot.subject(f, _tid, "well", _e.at)
		"boat":
			_S = _find_boat()
		"find":                                                # EXPLORE1
			var n = f.finds_view.nodes.get(str(_e.what).trim_prefix("find:")) if f.finds_view != null else null
			_S = Spot.boat(n) if n != null and is_instance_valid(n) and n.visible else {}
		_:
			_S = Spot.subject(f, _tid, str(_e.what), _e.at)
	if _S.is_empty():
		return how == "boat" and _wait_for_boat()
	_spot = Spot.new(f, _S, _B.get("stand") if str(_e.kind) == "year" else null)      # (from where he stood last year)
	state = "find"
	set_process(true)
	return true


## A boat of the town that lies still, near its houses. (Looked at twice.)
func _find_boat() -> Dictionary:
	var well: Vector2 = Towns.book(_tid).at
	var best: Node3D = null
	var near := float(C().boat_near)
	for from in [f.boats_node, f.moored_node]:
		if from == null:
			continue
		for b in from.get_children():
			if b is Node3D and b.is_visible_in_tree() and not b.is_queued_for_deletion():
				var d := Vector2(b.global_position.x, b.global_position.z).distance_to(well)
				if d < near and Spot.box_of(b).size.y > 0.8:
					near = d
					best = b
	if best == null or _boat_at.distance_to(best.global_position) > 0.6:
		_boat_at = best.global_position if best != null else Vector3.INF
		return {}
	_boat = best
	return Spot.boat(best)


func _still_there() -> bool:
	return is_instance_valid(_boat) and _boat.is_inside_tree() and _boat.global_position.distance_to(_boat_at) < 1.0


func _wait_for_boat() -> bool:                                # (it is looked for again at the next beat)
	_not_now = _e
	state = ""
	return true


# ---------------------------------------------------------------- from where, and the look

func _process(_d: float) -> void:
	var t0 := Time.get_ticks_usec()
	if not is_same(TownBook.books.get(_tid), _B):               # (that town is no more)
		forget()
		return
	match state:
		"find":
			if _spot.step(float(C().ms)):
				_spots = _apart(_spot.found, _B.get("stand") if str(_e.kind) == "number" else null)
				_spot = null
				if _spots.is_empty():
					_none("no place to see it from")
				else:
					state = "wait"
					set_process(false)
		"take":
			_put_isles_back()                                  # (the look itself was painted with the last picture)
			if _eye.got.size() > 0:
				_draw()
			elif _eye.went_wrong or Engine.get_process_frames() - _since > 400:
				_shut_eye()
				_none("nothing seen")
		"draw":
			if not _thread.is_alive():
				_thread.wait_to_finish()
				_thread = null
				_done(_result[0])
	pace = maxf(pace, (Time.get_ticks_usec() - t0) / 1000.0)


## The best places, each from another side than those before it (and than `not_from`: the year's end has that one).
static func _apart(found: Array, not_from = null) -> Array:
	var out := []
	for s in found:
		var d: Vector3 = (s.eye - s.aim).normalized()
		if not_from != null and ((not_from - s.aim) as Vector3).normalized().dot(d) > 0.86:
			continue
		if out.all(func(o): return (o.eye - o.aim).normalized().dot(d) < 0.86):
			out.append(s)
			if out.size() >= int(C().tries):
				break
	return out


func _take() -> void:
	var s: Dictionary = _spots[_tries]
	var size: Array = C().town.size if _S.kind == "town" else C().near.size
	_open_eye(Vector2i(size[0], size[1]), s.eye, s.aim, s.lens)
	if f.terrace_view != null:
		_isles = isles_near(f.terrace_view.main, f.cam, s.eye, s.aim)
	_since = Engine.get_process_frames()
	state = "take"
	set_process(true)


## A small view of its own, for one picture: no light, no shadow, no sky.
func _open_eye(size: Vector2i, eye: Vector3, aim: Vector3, lens: float) -> void:
	_shut_eye()
	_vp = SubViewport.new()
	_vp.name = "BookEye"
	_vp.size = size
	_vp.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
	_vp.positional_shadow_atlas_size = 0
	_vp.msaa_3d = f.get_viewport().msaa_3d                      # (as the game's own picture, so that the card has all its programs ready)
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cam := Camera3D.new()
	cam.cull_mask = (f.cam.cull_mask | NEAR) & ~MARK
	cam.fov = lens
	cam.near = 0.5
	cam.far = 1500.0
	var env := Environment.new()                               # no sky, no haze, no glow
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	cam.environment = env
	var c := Compositor.new()
	_eye = Eye.new()
	c.compositor_effects = [_eye]
	cam.compositor = c
	_vp.add_child(cam)
	add_child(_vp)
	cam.look_at_from_position(eye, aim)
	cam.current = true


## An island far from the player is drawn as one rough piece, without its terrace walls (main_land.gd, _far_islands). For a small view at `eye` it has its full shape, on a layer the player's camera does not
## see. What was changed, for isles_back. (Shared with the window, window_eye.gd.)
static func isles_near(m, cam: Camera3D, eye: Vector3, aim: Vector3) -> Array:
	var out := []
	for o in m.other_islands:
		if o.is_near or not UnknownSea.shows(str(o.name)):         # (FOG1: nor one that lies in the fog)
			continue
		var d := INF
		for p: Vector3 in [eye, aim]:
			var q: Vector2 = (Vector2(p.x, p.z) - o.at).abs() - Vector2(o.half, o.half)
			d = minf(d, Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length())
		if d >= float(Island.sea.far.near_within):
			continue
		var L := []
		for g: VisualInstance3D in o.near.find_children("*", "VisualInstance3D", true, false):
			L.append([g, g.layers])
			g.layers = NEAR
		for g: VisualInstance3D in ([o.far] if o.far is VisualInstance3D else []) + o.far.find_children("*", "VisualInstance3D", true, false):
			L.append([g, g.layers])
			g.layers = MARK
		o["window"] = true                                      # (_far_islands leaves it alone)
		o.near.visible = true
		out.append([o, L])
	if not out.is_empty():
		cam.cull_mask &= ~NEAR
	return out


static func isles_back(changed: Array) -> void:
	for e in changed:
		e[0].erase("window")
		if is_instance_valid(e[0].near):
			e[0].near.visible = e[0].is_near
		for q in e[1]:
			if is_instance_valid(q[0]):
				q[0].layers = q[1]


## Does nobody hold an island just now? (Never two at once: the second would put back what the first had changed.)
static func isles_free(m) -> bool:
	return not m.other_islands.any(func(o) -> bool: return o.has("window"))


func _put_isles_back() -> void:
	isles_back(_isles)
	_isles = []


func _shut_eye() -> void:
	_put_isles_back()
	if _eye != null:
		_eye.want = false
		_eye.let_go()
		_eye = null
	if _vp != null:
		_vp.queue_free()
		_vp = null


func _draw() -> void:
	var raw: PackedByteArray = _eye.got
	var s: Dictionary = _spots[_tries]
	var V := {"eye": s.eye, "aim": s.aim, "lens": s.lens, "near": 0.5, "far": 1500.0, "w": _vp.size.x, "h": _vp.size.y, "fine": float(C().town.fine) if _S.kind == "town" else 1.0,
		"points": s.points, "seen": s.seen, "town": _S.kind == "town"}
	_shut_eye()
	_raws.append([raw, V])
	if str(_e.kind) == "year" and _tries + 1 < _spots.size():    # (he will come back to this place every year: he looks from each before he chooses)
		_tries += 1
		state = "wait"
		set_process(false)
		return
	_stop = [false]
	_result = [null]
	_thread = Thread.new()
	_thread.start(_work.bind(_raws, _stop, _result, ProjectSettings.globalize_path(DIR)), Thread.PRIORITY_LOW)
	_raws = []
	state = "draw"


## On another processor: is it seen well (the best of what was seen, if there are several)? Then it is drawn and written down. out[0]: [the drawing's name, what is to be said of it, the view]; no name: why not.
static func _work(raws: Array, stop: Array, out: Array, dir: String) -> void:
	var best := []
	var good := 0.0
	var why := ""
	for r in raws:
		var J := Pen.judge(r[0], r[1], C())
		if J[1] > good:
			good = J[1]
			best = r
		elif J[0] != "":
			why = J[0]
	if best.is_empty():
		out[0] = ["", why, {}]
		return
	var t0 := Time.get_ticks_msec()
	var art := Pen.draw(best[0], best[1], stop)
	if art.is_empty() or art.p.is_empty():
		out[0] = ["", "broken off", {}]
		return
	out[0] = [keep(Pen.pack(art), dir), "%d strokes in %d ms%s" % [art.ends.size(), Time.get_ticks_msec() - t0, ", the best of %d" % raws.size() if raws.size() > 1 else ""], best[1]]


func _done(r) -> void:
	if r == null or r[0] == "":
		if str(_e.kind) == "year" and _B.has("stand"):         # (from where he stood last year it is not seen any more: he looks for a new place)
			_B.erase("stand")
			if not _begin({"tid": _tid, "e": _e}):
				_none("it is not there")
			return
		_tries += 1
		log_.append("%s: from place %d: %s" % [_e.kind, _tries, "" if r == null else r[1]])
		if _tries < _spots.size():
			state = "wait"
			set_process(false)
			return
		_none("seen well from nowhere")
		return
	if str(_e.kind) == "year":
		_B["stand"] = r[2].eye
	_e["art"] = r[0]
	log_.append("%s: %s, %s" % [_e.kind, r[0], r[1]])
	state = ""
	set_process(false)
	drawn.emit(_e)                                             # (an open page shows it)


func _none(why: String) -> void:
	_e["art"] = ""
	log_.append("%s: none, %s" % [_e.kind, why])
	state = ""
	set_process(false)


# ---------------------------------------------------------------- kept beside the saved games

## Written beside first and then put in its place, so that there is never half a drawing. Its name ("" = it could not be written).
## (WINDOW1 keeps its pictures the same way: `ext`, and `first`, what the name begins with.)
static func keep(d: PackedByteArray, dir := DIR, ext := ".pen", first := "") -> String:
	DirAccess.make_dir_recursive_absolute(dir)
	var h := HashingContext.new()
	h.start(HashingContext.HASH_MD5)
	h.update(d)
	var id := first + h.finish().hex_encode().left(16 if first == "" else 8)
	var to := "%s/%s%s" % [dir, id, ext]
	if FileAccess.file_exists(to) and FileAccess.get_file_as_bytes(to) == d:
		return id
	var w := FileAccess.open(to + ".part", FileAccess.WRITE)
	if w == null:
		return ""
	w.store_buffer(d)
	w.close()
	if w.get_error() != OK and w.get_error() != ERR_FILE_EOF or DirAccess.rename_absolute(to + ".part", to) != OK:
		return ""
	return id


## {} = there is none (missing, or not whole).
static func fetch(id: String, dir := DIR) -> Dictionary:
	if id == "" or not id.is_valid_filename():
		return {}
	var at := "%s/%s.pen" % [dir, id]
	return Pen.unpack(FileAccess.get_file_as_bytes(at)) if FileAccess.file_exists(at) else {}


## How wide and high a drawing is (0, 0: there is none).
static func size_of(id: String) -> Vector2:
	var at := "%s/%s.pen" % [DIR, id]
	var r := FileAccess.open(at, FileAccess.READ) if id.is_valid_filename() and FileAccess.file_exists(at) else null
	return Pen.size_of(r.get_buffer(16)) if r != null else Vector2.ZERO


## The drawings all towns' books speak of (a saved game has them near its beginning: save_game.gd, "_pens").
static func names(books: Dictionary) -> Array:
	var out := []
	for tid in books:
		for e in books[tid].entries:
			if str(e.get("art", "")) != "" and not out.has(str(e.art)):
				out.append(str(e.art))
	return out


## When the game is opened: drawings no saved game speaks of go. Only older ones than `before` (a moment in unix time), and none at all when a saved game cannot be read. Answers how many went.
static func tidy(saves: String, before: float, sub := "drawings", key := "_pens") -> int:      # (sub, key: WINDOW1's pictures)
	var dir := saves + "/" + sub
	if not DirAccess.dir_exists_absolute(dir):
		return 0
	var used := {}
	for n in DirAccess.get_files_at(saves):
		if not ".save" in n:
			continue
		var r := FileAccess.open(saves + "/" + n, FileAccess.READ)
		if r == null:
			return 0
		for i in 400:                                          # (it stands before everything big)
			if r.eof_reached():
				break
			var l := r.get_line()
			if l.begins_with("\"%s\": [" % key):
				for q in l.get_slice("[", 1).get_slice("]", 0).split(",", false):
					used[q.strip_edges().trim_prefix("\"").trim_suffix("\"")] = true
				break
	var gone := 0
	for n in DirAccess.get_files_at(dir):
		var at := dir + "/" + n
		if not used.has(n.get_basename()) and FileAccess.get_modified_time(at) < before:
			gone += int(DirAccess.remove_absolute(at) == OK)
	return gone


# ---------------------------------------------------------------- shown on the page

signal shaped(id: String)
signal drawn(e: Dictionary)

var shapes := {}                           # drawing -> its ink as a mesh (null: it is being made, or there is none), a few at a time


## The ink of a drawing for a page where one dot of the screen is `dot` of its measures: null until it is there (then `shaped` is sent). Made beside the game.
func shape(id: String, ink: Color, dot: float) -> ArrayMesh:
	var key := "%s %.2f" % [id, dot]
	if shapes.has(key):
		return shapes[key]
	if shapes.size() > 24:
		shapes.clear()
	shapes[key] = null
	WorkerThreadPool.add_task(_shape_aside.bind(id, key, ink, dot, get_instance_id()), false, "a drawing of the town's book")
	return null


static func _shape_aside(id: String, key: String, ink: Color, dot: float, me: int) -> void:
	var a := fetch(id)
	if a.is_empty():
		return
	var s := Pen.shape(a, ink, dot, float(C().bold))
	(func() -> void:
		var o = instance_from_id(me)
		if o != null and not s[2].is_empty():
			var A := []
			A.resize(Mesh.ARRAY_MAX)
			A[Mesh.ARRAY_VERTEX] = s[0]
			A[Mesh.ARRAY_COLOR] = s[1]
			A[Mesh.ARRAY_INDEX] = s[2]
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
			o.shapes[key] = m
			o.shaped.emit(id)).call_deferred()
