class_name NetThrow
extends RefCounted
## H2: when the man in a fishing gozzo gets up, throws his round net, hauls it in and sits down again. Rules only: nothing here draws
## (scripts/net_show.gd does). One of these for each fishing boat; go() is told once a frame how long the boat has left at its place.
## The movement is one clock of three parts: getting up (0 to up), a throw (up to lay; it ends as it began, so it can be done again) and
## laying the net away and sitting down (lay to end). Numbers: data/net.json.

static var cfg := {}
static var all: Array = []             # weak references to every boat's: two near each other do not throw at the same moment

var times := {}                        # up, lay, end, and in the clock's own seconds: release, land, haul, lift, shake
var t := -1.0                          # where in the movement he is; less than 0 = sitting, the net in the boat
var rate := 1.0                        # how fast it runs now
var thrown := 0                        # throws hauled in on this trip
var lay := false                       # the oars are to be laid in
var at := Vector2.ZERO                 # where the boat is
var pace := 1.0
var first := 0.0                       # seconds he waits before the first throw
var _look := 1.0                       # how fast the waiting for the net runs, this throw
var _back := -1.0                      # going back over what he did: to where (0 = sitting, `up` = the net in his hands, then away with it)
var _waited := 0.0
var _clear := true
var _todo := 1                         # throws that still fit, this one with them
var _gather := 1.0                     # how fast he gathers, so as not to throw with his neighbour
var _rng := RandomNumberGenerator.new()


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/net.json"))


static func on() -> bool:
	return StoneRun.on("net") and StoneRun.on("gozzo")


func _init(place: int, when: Dictionary) -> void:
	ready()
	times = when
	_rng.seed = hash([place, "net"])
	var W: Dictionary = cfg.throwing
	pace = float(W.pace) * (1.0 + float(W.differ) * (2.0 * _rng.randf() - 1.0))
	first = float(W.first) * _rng.randf()
	_look = lerpf(float(W.look), 1.0, _rng.randf())
	all.append(weakref(self))


## The boat is at its mooring, or on its way: a new trip.
func ashore() -> void:
	t = -1.0
	thrown = 0
	lay = false
	_waited = 0.0
	_back = -1.0


## On its way out, this many seconds before it is there: he lays the oars in while it runs on by itself, so as to be ready. stay: the seconds it
## will be there; if they are too few for a throw the oars stay out.
func comes(left: float, stay: float) -> bool:
	lay = left < float(cfg.throwing.comes) and fits(stay - 1.0) > 0
	return lay


func busy() -> bool:
	return t >= 0.0


## Is the net in the water, or on its way there or back: the boat must not leave.
func wet() -> bool:
	return t > float(times.release) - 0.6 and t < float(times.shake)


## Seconds a whole outing with so many throws takes at this rate, the oars laid in and put out again.
func need(throws: int, r: float) -> float:
	return _moves(throws) / r + float(cfg.throwing.spare) + _oars()


## How many throws fit in this time (0: not even one).
func fits(left: float) -> int:
	var n := 0
	while n < 20 and need(n + 1, _fastest()) <= left:
		n += 1
	return n


func _moves(throws: int) -> float:
	return float(times.up) + throws * _throw() + float(times.end) - float(times.lay)


func _throw() -> float:
	return float(times.lay) - float(times.up)


func _oars() -> float:
	return float(cfg.trip.oars_seconds)


## Seconds a boat fishes, enough for two throws (without the net: gozzo.json trip.fish).
static func fish() -> float:
	ready()
	return float(cfg.trip.fish)


## fishing: is the boat at its fishing place. left: real seconds until it has to leave (as the game's clock runs now; INF = no telling).
## settled: the oars are laid in and he sits still. seconds: real ones since the last frame, 0 while the game is paused.
func go(fishing: bool, left: float, settled: bool, seconds: float) -> void:
	if seconds <= 0.0:
		return
	if t < 0.0:
		if not fishing:
			lay = false
			_waited = 0.0
			return
		_waited += seconds
		var n := fits(left)
		lay = n > 0 if lay or settled else fits(left - _oars() - 1.0) > 0   # (not laid in for nothing: they take a moment too)
		if n > 0 and settled and (_waited >= first or left - need(n, _fastest()) < float(cfg.throwing.early)):   # (he does not sit so long that it costs him a throw)
			_start(left)
		return
	if not fishing:
		left = 0.0
	if _back >= 0.0:
		t -= seconds * _hurries(t - _back + (float(times.end) - float(times.lay) if _back > 0.0 else 0.0), left)
		if t <= _back:
			t = float(times.lay)
			if _back == 0.0:
				_sit()
			_back = -1.0
		return
	var was := t
	t += seconds * _speed(left)
	if was < float(times.lay) and t >= float(times.lay):         # hauled in and emptied: again, or away with it
		thrown += 1
		var over := t - float(times.lay)
		if left - over >= need(1, _fastest()) - float(times.up) / _fastest():
			t = float(times.up) + over
			_look = lerpf(float(cfg.throwing.look), 1.0, _rng.randf())
			_plan(left)
			if not _clear:                                # no moment free of the neighbours' throws: he puts it away, and may take it up again later
				t = float(times.lay) + over
				_todo = 0
	elif t >= float(times.end):
		_sit()


func _sit() -> void:
	t = -1.0
	_back = -1.0
	lay = false
	_waited = -float(cfg.throwing.first) * _rng.randf()          # a rest before he takes it up again, if the day is long


func _fastest() -> float:
	return maxf(pace, float(cfg.throwing.fastest))


func _start(left: float) -> void:
	_plan(left)
	if not _clear:                                            # a neighbour is about to throw: he sits a moment longer
		return
	t = 0.0


## How fast he goes, with this much time left: as many throws as fit, and his own pace if that is enough.
func _plan(left: float) -> void:
	var done := maxf(t, 0.0)
	var n := 1
	while need(n + 1, _fastest()) - done / _fastest() <= left and n < 20:
		n += 1
	_todo = n
	rate = clampf((_moves(n) - done) / maxf(left - float(cfg.throwing.spare) - _oars(), 0.1), pace, _fastest()) if n <= 3 else pace
	# not with a neighbour: gather a little slower, until his throw falls clear of theirs; if it never does, as clear as it can be
	var W: Dictionary = cfg.throwing
	var best := -1.0
	_gather = 1.0
	var hurry := _fastest() / rate
	for k in 36:
		var r := lerpf(1.0, float(W.slow), k / 25.0) if k < 26 else lerpf(1.0, hurry, (k - 25) / 10.0)
		if k > 0 and r < 1.0 and (float(times.release) - done) / (rate * r) + (_moves(n) - float(times.release)) / _fastest() > left - float(W.spare) - _oars():
			continue                                          # (so slow that the time would no longer do: he would have to sit down again)
		var gap := _gap((float(times.release) - done) / (rate * r))
		if gap > best + 0.01:
			best = gap
			_gather = r
		if gap >= float(W.together):
			break
	_clear = best >= float(W.least)


## How many seconds lie between this moment and the nearest neighbour's throw.
func _gap(mine: float) -> float:
	var gap := INF
	for i in range(all.size() - 1, -1, -1):
		var o: NetThrow = all[i].get_ref()
		if o == null:
			all.remove_at(i)
		elif o != self and o.t >= 0.0 and o._back < 0.0 and o.at.distance_to(at) < float(cfg.throwing.near):
			gap = minf(gap, absf(o.until_throw() - mine))
	return gap


## Seconds until the net leaves his hands; less than 0: since it did.
func until_throw() -> float:
	return (float(times.release) - t) / (rate * (_gather if t < float(times.release) else 1.0))


## How fast he goes when so much of the clock has to be done in the time left: his own fastest, and more only when the game has been made faster in the
## middle of a throw; then he works as much faster as everything else runs, so that he is not still hauling while his fish is carried ashore.
func _hurries(todo: float, left: float) -> float:
	return clampf(todo / maxf(left - _oars(), 0.2), _fastest(), float(cfg.throwing.flat_out))


func _speed(left: float) -> float:
	var W: Dictionary = cfg.throwing
	var ends := float(times.end) - t
	var short := ends / _fastest() + _oars() > left
	if short:                                                     # the day's clock runs faster than when he began
		if t < float(times.up) - 1.0:                             # nothing taken up yet: he sits down again
			_back = 0.0
			return 0.0
		if t >= float(times.up) and t < float(times.gathered):    # still gathering: he lays it away again
			_back = float(times.up)
			return 0.0
	var r := _hurries(ends, left) if short else rate
	if t < float(times.release):
		return r * (_gather if not short else 1.0)
	if t > float(times.sunk) and t < float(times.haul):
		if short:
			return maxf(float(W.dull), r)
		if (ends + (_todo - 1) * _throw()) / rate + float(W.spare) + _oars() + (float(times.haul) - t) * (1.0 / _look - 1.0) / rate < left:
			return r * _look
	return r
