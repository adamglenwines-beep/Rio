class_name Gulls
extends RefCounted
## GULL1 (30 Dec 2026, Adam: "Sea gulls following fishing ship"): how gulls fly and where they sit. Rules only: no node, no drawing, and nothing in the game's rules asks them. Who tells them where the
## boats and the perches are, and draws them: gulls_view.gd. Numbers: data/gulls.json.
##
## A gull glides from point to point round its boat: it leans over, and the lean brings it round (the steeper the tighter), so no two rounds are alike. It beats its wings to climb, to
## gather way and now and then between two glides. One may drop to the water, one may hang in the wind beside the mast. They are carried along with their boat, so its speed (10x too) never leaves them behind.
## Chance is seeded from the boat's name or the perch's place.
##
## Told from outside:
##   flocks   key -> {"at": Vector2, "vel": Vector2 (metres a real second), "bow": Vector2, "kind": as in data keep, "n": how many it should have, "side": where the sail is not (1 port, -1 starboard)}
##   perches  key -> {"at": Vector3 (where the feet stand), "from": Vector3 (a free spot in the air to come from), "yaw"}
##   solids   [{"at": Vector2, "bow": Vector2, "kind", "free": the side of the mast without a sail (1 port, -1 starboard, 2: no sail is set)}]: boats near by, each the same dictionary from picture to picture
##   top      Callable(cell: Vector2i) -> float: how high the highest thing in that square of CELL metres is (-INF: open water); asked once for each square, until new_ground()
##   water    Callable(Vector2) -> float: how high the water is there just now

const CELL := 4.0
const REACH := 7                        # squares: how far round a square the room over things is looked for

static var cfg := {}


## One gull.
class Bird:
	var home := ""                      # its boat (a key of flocks), or its perch (a key of perches)
	var sits := false                   # one of those that have a perch
	var no := 0
	var rng := RandomNumberGenerator.new()
	var mode := "loop"                  # loop, dip, touch, hang, gone (on its way out), land (down to its perch), rise (up from it), sit
	var t := 0.0                        # seconds this goes on yet
	var wait := 0.0                     # seconds until it comes into sight, or until it leaves
	var pos := Vector3.ZERO
	var yaw := 0.0
	var v := 7.0
	var vy := 0.0
	var vel := Vector3.ZERO             # hanging
	var carry := Vector2.ZERO           # what its boat takes it along
	var bank := 0.0
	var lean := 0.0                     # the lean it wants
	var want_y := 0.0
	var pitch := 0.0
	var phase := 0.0
	var amp := 0.0                      # how strongly it beats
	var beats := 0.0                    # seconds of beating left
	var glide := 3.0                    # seconds of gliding left
	var fold := 0.0
	var legs := 0.0
	var head := 0.0
	var head_to := 0.0
	var head_t := 0.0
	var fade := 0.0
	var goal := Vector3.ZERO            # beside its boat (x, z), over the water (y)
	var sense := 1.0
	var cruise := 7.0
	var way := []                       # the four points of the curve down to a perch or up from it
	var from := Vector3.INF             # the free air over its perch
	var long := 1.0
	var shade := 0.5
	var turn := 0
	var near := []                      # the boats it has to look out for
	var asks := 0                       # pictures until it looks for them again


var birds: Array[Bird] = []
var flocks := {}
var perches := {}
var solids := []
var top := Callable()
var water := Callable()
var times := 1.0                        # the speed of the game (a flock comes and goes sooner in a fast one)
var wind := Vector2(0, 1)               # where the wind blows to
var pushed := 0                         # how often one had to be held off a mast or a hull (for the tests)
var _floor := {}                        # corner of the grid -> how low one may fly there
var _tops := {}                         # square -> what `top` said
var _until := 0
var _had := []
var _has := {}                          # flock or perch -> how many it had at the last look
var _next := {}                         # flock -> [seconds until one drops to the water, until one hangs in the wind, the clock of its chance]


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/gulls.json"))


func _init() -> void:
	ready()


## Is this catch fish, so that gulls come for it? (Bread, lemons and what is gathered on the shore are landings too, in the rules.)
static func fishy(L: Dictionary) -> bool:
	return int(L.get("n", 0)) > 0 and str(L.get("park", "")) != "house" and str(L.get("good", "fish")) in ["fish", "tuna", "anchovies", "<null>", ""]


## Are gulls about at this hour? 0 = none, 1 = all; those that sit come and go one by one (own: 0 to 1).
static func about(hour: float, own := 0.0) -> bool:
	var D: Array = cfg.day
	var by := float(cfg.one_by_one)
	var h := fposmod(hour, 24.0)
	return h >= float(D[0]) + own * by and h < float(D[1]) - (1.0 - own) * by * 0.8


## How many for a boat with so many fish aboard. most: its own most.
static func many(fish: int, key: String) -> int:
	if fish <= 0:
		return 0
	var B: Array = cfg.birds
	var most := int(B[0]) + 1 + absi(hash(key)) % (int(B[1]) - int(B[0]))
	return mini(most, int(B[0]) + int(fish / float(cfg.fish_each)))


static func by_day(hour: float) -> bool:
	return fposmod(hour, 24.0) >= float(cfg.day[0]) and fposmod(hour, 24.0) < float(cfg.day[1])


func forget() -> void:
	birds = []
	_has = {}
	_had = []
	flocks = {}
	perches = {}
	_next = {}
	new_ground()


func has(key: String) -> bool:
	return int(_has.get(key, 0)) > 0


func new_ground() -> void:
	_floor = {}
	_tops = {}


## Is the room round this spot known already? If not, a little more of it is found out (at most `us` microseconds of it), so that no picture waits for it.
func knows(p: Vector2, us: int) -> bool:
	var c := Vector2i(roundi(p.x / CELL), roundi(p.y / CELL))
	var since := Time.get_ticks_usec()
	for r in 8:
		for x in range(-r, r + 1):
			for y in ([-r, r] if absi(x) < r else range(-r, r + 1)):
				if not _floor.has(c + Vector2i(x, y)):
					_corner(c + Vector2i(x, y))
					if Time.get_ticks_usec() - since > us:
						return false
	return true


# ---------------------------------------------------------------- where there is room

## How low one may fly here: over water nearly down to it, over anything else `clear` metres above; beside a thing that falls away as a slope, so nobody has to climb straight up before a wall.
func low(p: Vector2) -> float:
	var g := p / CELL
	var c := Vector2i(floori(g.x), floori(g.y))
	var u := g - Vector2(c)
	var a := lerpf(_corner(c), _corner(c + Vector2i(1, 0)), u.x)
	var b := lerpf(_corner(c + Vector2i(0, 1)), _corner(c + Vector2i(1, 1)), u.x)
	return lerpf(a, b, u.y)


func _corner(c: Vector2i) -> float:
	var had = _floor.get(c)
	if had != null:
		return had
	if _floor.size() > 20000:
		_floor = {}
	var F: Dictionary = cfg.fly
	var h := 0.2
	if top.is_valid():
		for x in range(-REACH, REACH):
			for y in range(-REACH, REACH):
				var q := c + Vector2i(x, y)
				var known = _tops.get(q)
				if known == null:
					known = top.call(q)
					_tops[q] = known
				var t: float = known
				if t > h - float(F.clear):
					# how far that square is from this corner, at the nearest (its own neighbours count whole: what lies between two corners is never lower than what stands there)
					var d := Vector2(maxf(0.0, maxf(x, -x - 1)), maxf(0.0, maxf(y, -y - 1))).length() * CELL
					h = maxf(h, t + float(F.clear) - maxf(0.0, d - CELL * 0.5) * float(F.slope))
	_floor[c] = h
	return h


## Is this spot in a hull, a sail or a mast? The shortest way out of it, to the side or up (zero = it is in none). by: metres of room more; those: the boats that count (all of them if not given).
func _held(p: Vector3, by := 0.0, those := solids) -> Vector3:
	for s in those:
		var d := Vector2(p.x, p.z) - (s.at as Vector2)
		if absf(d.x) > 13.0 or absf(d.y) > 13.0:
			continue
		var K: Dictionary = cfg.keep.get(s.kind, cfg.keep.other)
		var bow: Vector2 = s.bow
		var port := Vector2(bow.y, -bow.x)
		var along := d.dot(bow)
		var across := d.dot(port)
		var r := float(K.sail[0]) + by
		if p.y < float(K.sail[1]) + by and float(K.sail[0]) > 0.0:
			var up := float(K.sail[1]) + by - p.y
			var free := float(s.get("free", 0.0))
			if free == 2.0:                                         # no sail is set: the yard lies over the boat's middle line
				var c := 1.5 + by * 0.4 - absf(across)
				if c > 0.0 and absf(along) < r + 1.0:
					var way := port * c * (1.0 if across >= 0.0 else -1.0)
					return Vector3(0, up, 0) if up < c else Vector3(way.x, 0, way.y)
			else:
				var m := d - bow * float(K.mast)
				var far := m.length()
				if far < r:
					var out := r - far
					var way := (m / far if far > 0.01 else port) * out
					if free != 0.0:                                     # beside the mast on the side where the sail is not there is room, from 5.5 metres up
						var free_way := port * free * maxf(0.0, 1.7 + by * 0.3 - m.dot(port) * free)
						var there := Vector3(free_way.x, maxf(0.0, 5.5 - p.y), free_way.y)      # (into that room, by the shortest way)
						if there == Vector3.ZERO:
							continue
						if there.length() < minf(up, out):
							return there
					return Vector3(0, up, 0) if up < out else Vector3(way.x, 0, way.y)
		if p.y < float(K.hull[2]) + by:
			var a := float(K.hull[0]) + by - absf(along)
			var c := float(K.hull[1]) + by - absf(across)
			if a > 0.0 and c > 0.0:
				var up := float(K.hull[2]) + by - p.y
				if up < minf(a, c):
					return Vector3(0, up, 0)
				var way := port * c * (1.0 if across >= 0.0 else -1.0) if c < a else bow * a * (1.0 if along >= 0.0 else -1.0)
				return Vector3(way.x, 0, way.y)
	return Vector3.ZERO


# ---------------------------------------------------------------- who there is

## So many seconds go by. at_once: the camera has only just come here: they are there already.
func step(dt: float, at_once := false) -> void:
	_until -= 1
	if _until <= 0 or at_once or _had != [flocks.size(), perches.size()]:      # (who has come and who should go: every sixth picture, and at once when a boat or a perch has come or gone)
		_until = 6
		_had = [flocks.size(), perches.size()]
		_muster(at_once)
	if dt <= 0.0:
		return
	dt = minf(dt, 0.1)
	for key in flocks:
		_turns(key, dt)
	var hurry := clampf(times, 1.0, 5.0)                       # (at 10x an evening is over in seconds)
	for i in range(birds.size() - 1, -1, -1):
		var b := birds[i]
		if b.wait > 0.0 and b.mode != "sit":
			b.wait -= dt * hurry
			if b.mode != "gone" and b.fade == 0.0:
				if b.wait <= 0.0 and not b.sits:
					if flocks.has(b.home):
						_place(b, flocks[b.home], false)
					else:                                       # (its boat went while it was on its way)
						_away(b, 0)
				continue
		_fly(b, dt)
		if b.mode == "gone" and b.fade <= 0.0 and b.wait <= 0.0:
			birds.remove_at(i)


## Each boat has as many as it should, each perch its own; whoever has no boat and no perch any more goes.
func _muster(at_once: bool) -> void:
	var has := {}
	_has = has
	for b in birds:
		if b.mode == "gone" or b.mode == "rise" and not b.sits:
			continue
		if b.sits:
			if not perches.has(b.home):
				_up_and_away(b)
			else:
				has[b.home] = true
			continue
		var F: Dictionary = flocks.get(b.home, {})
		var n := int(has.get(b.home, 0))
		if F.is_empty() or n >= int(F.n):
			_away(b, n)
		has[b.home] = n + 1
	for key in flocks:
		var F: Dictionary = flocks[key]
		for no in range(int(has.get(key, 0)), int(F.n)):
			birds.append(_comes(key, F, no, at_once))
			has[key] = no + 1
	for key in perches:
		if not has.has(key):
			birds.append(_sitter(key, at_once))


func _new(key: String, no: int) -> Bird:
	var b := Bird.new()
	b.home = key
	b.no = no
	b.rng.seed = hash([key, no, "gull"])
	b.sense = 1.0 if b.rng.randf() < 0.5 else -1.0
	b.cruise = b.rng.randf_range(cfg.fly.speed[0], cfg.fly.speed[1])
	b.v = b.cruise
	b.phase = b.rng.randf()
	b.shade = b.rng.randf()
	b.turn = no
	b.near = solids
	b.glide = b.rng.randf_range(0.5, cfg.fly.rest[1])
	return b


func _comes(key: String, F: Dictionary, no: int, at_once: bool) -> Bird:
	var b := _new(key, no)
	b.wait = 0.0 if at_once else no * float(cfg.each_s) * b.rng.randf_range(0.7, 1.3)
	_place(b, F, at_once)
	return b


func _place(b: Bird, F: Dictionary, at_once: bool) -> void:
	var r := b.rng.randf_range(cfg.fly.round[0], cfg.fly.round[1]) if at_once else float(cfg.come.from)
	var best := Vector2.ZERO
	var least := INF
	for i in 6:                                                # from where there is most room: from over the sea
		var q := Vector2.from_angle(b.rng.randf() * TAU) * r
		var h := low(F.at + q)
		if h < least - 0.5:
			least = h
			best = q
	var at: Vector2 = F.at + best
	b.pos = Vector3(at.x, maxf(least + 1.0, b.rng.randf_range(cfg.fly.high[0], cfg.fly.high[1]) + (0.0 if at_once else 5.0)), at.y)
	b.pos += _held(b.pos, 0.6)
	b.yaw = atan2(-best.x, -best.y) + (b.sense * 1.4 if at_once else 0.0)
	b.carry = F.vel
	_point(b, F)


## Its fish is ashore: it breaks off, one after the other.
func _away(b: Bird, nth: int) -> void:
	if b.fade <= 0.0:                                          # (it had not come yet)
		b.wait = 0.0
	else:
		b.wait = nth * float(cfg.gone.each_s) + b.rng.randf() * 0.6
	b.t = b.rng.randf_range(cfg.gone.s[0], cfg.gone.s[1])
	b.mode = "gone"
	b.beats = 0.0
	var at := Vector2(b.pos.x, b.pos.z)
	var best := Vector2(0, 1)
	var least := INF
	for i in 8:                                                # out over the sea
		var d := Vector2.from_angle(TAU * (i + b.rng.randf()) / 8.0)
		var h := maxf(low(at + d * 30.0), low(at + d * 80.0)) - d.dot(Vector2(sin(b.yaw), cos(b.yaw))) * 2.0
		if h < least:
			least = h
			best = d
	at += best * float(cfg.gone.out)
	b.goal = Vector3(at.x, b.pos.y + float(cfg.gone.up), at.y)


func _up_and_away(b: Bird) -> void:
	if b.mode in ["sit", "land"] and b.fade > 0.0:
		_rises(b)
	b.sits = false
	if b.mode != "rise":
		_away(b, 0)


## Somebody comes too near: up, a turn in the air, and back when it is quiet again.
func scare(b: Bird) -> void:
	if b.mode in ["sit", "land"] and b.fade > 0.3:
		_rises(b)


func _sitter(key: String, at_once: bool) -> Bird:
	var b := _new(key, 0)
	b.sits = true
	var P: Dictionary = perches[key]
	b.from = P.from
	if at_once:
		_sits(b, P)
	else:                                                       # it comes flying, from over the sea if it can
		b.pos = P.from
		var best := Vector2(0, 1)
		var least := INF
		for i in 8:
			var d := Vector2.from_angle(TAU * i / 8.0)
			var h := low(Vector2(b.pos.x, b.pos.z) + d * float(cfg.come.from))
			if h < least:
				least = h
				best = d
		b.pos += Vector3(best.x, 0, best.y) * float(cfg.come.from)
		b.pos.y = maxf(least + 2.0, b.pos.y + 5.0)
		b.yaw = atan2(-best.x, -best.y)
		b.mode = "loop"
		b.t = 0.0
		b.goal = P.from
	return b


func _sits(b: Bird, P: Dictionary) -> void:
	b.mode = "sit"
	b.pos = P.at + Vector3(0, foot(), 0)
	b.yaw = float(P.yaw)
	b.fold = 1.0
	b.legs = 1.0
	b.amp = 0.0
	b.bank = 0.0
	b.pitch = 0.0
	b.carry = Vector2.ZERO
	b.t = b.rng.randf_range(cfg.sit.stay[0], cfg.sit.stay[1])


static func foot() -> float:
	return (float(cfg.sit.foot) - float(cfg.sit.dig)) * float(cfg.size)


# ---------------------------------------------------------------- what each does

## Whose turn is it to drop to the water, or to hang in the wind?
func _turns(key: String, dt: float) -> void:
	var F: Dictionary = flocks[key]
	if not _next.has(key):
		var r := RandomNumberGenerator.new()
		r.seed = hash([key, "turns"])
		_next[key] = [r.randf_range(2.0, cfg.dip.every[1]), r.randf_range(3.0, cfg.hang.every[1]), r]
	var N: Array = _next[key]
	N[0] -= dt
	N[1] -= dt
	if N[0] > 0.0 and N[1] > 0.0:
		return
	var rng: RandomNumberGenerator = N[2]
	var slow: bool = (F.vel as Vector2).length() < float(cfg.dip.still)
	var K: Dictionary = cfg.keep.get(F.kind, cfg.keep.other)
	var free := birds.filter(func(b: Bird): return b.home == key and not b.sits and b.mode == "loop" and b.fade >= 1.0)
	if N[0] <= 0.0:
		N[0] = rng.randf_range(cfg.dip.every[0], cfg.dip.every[1])
		if slow and free.size() > 1 and not F.get("shore", false):
			free.sort_custom(func(a: Bird, b: Bird): return a.pos.y < b.pos.y)
			var b: Bird = free.pop_front()
			var bow: Vector2 = F.bow
			for i in 5:
				var q := -bow * (float(K.hull[0]) + rng.randf_range(cfg.dip.behind[0], cfg.dip.behind[1])) + Vector2(bow.y, -bow.x) * rng.randf_range(-5.0, 5.0)
				var down := Vector3(F.at.x + q.x, 0.4, F.at.y + q.y)
				if low(F.at + q) < 0.6 and [0.0, 0.2, 0.4, 0.6].all(func(u: float) -> bool: return _held(down.lerp(b.pos, u), 1.5) == Vector3.ZERO):      # (no other boat there, nor on the way down)
					b.goal = Vector3(q.x, 0.0, q.y)
					b.mode = "dip"
					b.t = 7.0
					break
	if N[1] <= 0.0:
		N[1] = rng.randf_range(cfg.hang.every[0], cfg.hang.every[1])
		var kind := str(F.kind).get_slice("_", 0)
		if slow and free.size() > 1 and cfg.hang.beside.has(kind) and not F.get("shore", false) and not birds.any(func(b: Bird): return b.home == key and b.mode == "hang"):
			var side: float = float(F.get("side", 0.0))
			if side == 0.0:
				side = 1.0 if rng.randf() < 0.5 else -1.0
			var at := _beside(F, kind, side)
			if low(F.at + Vector2(at.x, at.z)) < at.y - 0.8:
				free.sort_custom(func(a: Bird, b: Bird): return a.pos.distance_squared_to(_real(at, F)) < b.pos.distance_squared_to(_real(at, F)))
				var b: Bird = free[0]
				b.mode = "hang"
				b.sense = side
				b.t = rng.randf_range(cfg.hang["for"][0], cfg.hang["for"][1])
				b.vel = Vector3(sin(b.yaw) * b.v, b.vy, cos(b.yaw) * b.v)


## Beside the mast, as a place seen from the boat's middle (x, z as on the map).
func _beside(F: Dictionary, kind: String, side: float) -> Vector3:
	var bow: Vector2 = F.bow
	var q := bow * float(cfg.keep.get(F.kind, cfg.keep.other).mast) + Vector2(bow.y, -bow.x) * side * float(cfg.hang.beside[kind])
	return Vector3(q.x, float(cfg.hang.high[kind]), q.y)


static func _real(at: Vector3, F: Dictionary) -> Vector3:
	return Vector3(F.at.x + at.x, at.y, F.at.y + at.z)


## The next point it makes for on its round.
func _point(b: Bird, F: Dictionary) -> void:
	var G: Dictionary = cfg.fly
	var mid: Vector2 = -(F.bow as Vector2) * float(G.behind)
	var from: Vector2 = Vector2(b.pos.x, b.pos.z) - F.at - mid
	if b.rng.randf() < float(G.turns):
		b.sense = -b.sense
	var best := Vector3.ZERO
	var least := INF
	for i in 5:                                                 # five to choose from: the first with room; near a town they keep to the sea's side
		var a: float = from.angle() + b.sense * deg_to_rad(b.rng.randf_range(G.leg[0], G.leg[1]))
		if b.rng.randf() < float(G.over):
			a = from.angle() + PI + b.rng.randf_range(-0.5, 0.5)
		var q := mid + Vector2.from_angle(a) * lerpf(G.round[0], G.round[1], pow(b.rng.randf(), 1.3))
		var y := lerpf(G.high[0], G.high[1], pow(b.rng.randf(), 1.4))
		var h := low(F.at + q)
		var worse := maxf(0.0, h + 1.0 - y) + (3.0 if _held(Vector3(F.at.x + q.x, y, F.at.y + q.y), 0.5) != Vector3.ZERO else 0.0)
		if worse < least:
			least = worse
			best = Vector3(q.x, maxf(y, h + 1.0), q.y)
		if worse <= 0.0:
			break
	b.goal = best
	b.t = b.rng.randf_range(4.0, 7.5)


func _fly(b: Bird, dt: float) -> void:
	match b.mode:
		"sit":
			_sit(b, dt)
			return
		"land", "rise":
			_curve(b, dt)
			return
		"hang":
			_hang(b, dt)
			return
	var F: Dictionary = flocks.get(b.home, {})
	var P: Dictionary = perches.get(b.home, {}) if b.sits else {}
	b.t -= dt
	if b.mode == "gone":
		var hurry := clampf(times, 1.0, 5.0)
		b.t -= dt * (hurry - 1.0)
		b.fade = move_toward(b.fade, 0.0 if b.t < float(cfg.gone.fade) and b.wait <= 0.0 else 1.0, dt * minf(hurry, 3.0) / float(cfg.gone.fade)) if b.fade > 0.0 else 0.0
		if b.t < -6.0:
			b.fade = 0.0
	else:
		b.fade = minf(1.0, b.fade + dt / float(cfg.come.fade))
	b.carry = b.carry.lerp(F.vel if not F.is_empty() and b.mode != "gone" else Vector2.ZERO, 1.0 - exp(-dt * 2.0))
	var at := Vector2(b.pos.x, b.pos.z)
	var goal := b.goal
	if b.sits:
		if b.t <= 0.0:                                          # it has had its turn in the air
			goal = P.from
			if b.pos.distance_to(goal) < 5.0 and b.fade >= 1.0:
				_lands(b, P)
				return
			if b.t < -25.0:                                       # (it never quite gets there: another round)
				b.t = 4.0
		elif at.distance_to(Vector2(goal.x, goal.z)) < 4.0 or b.turn % 240 == 0:
			_round_perch(b, P)
			goal = b.goal
	elif b.mode != "gone":
		if F.is_empty():
			return
		goal = _real(b.goal, F)
		if b.mode == "loop" and (b.t <= 0.0 or at.distance_to(Vector2(goal.x, goal.z)) < 3.5):
			_point(b, F)
			goal = _real(b.goal, F)
		elif b.mode == "dip":
			goal.y = 0.45
			if b.t <= 0.0:
				b.mode = "loop"
			elif b.pos.y < 1.0 and at.distance_to(Vector2(goal.x, goal.z)) < 2.2:
				b.mode = "touch"
				b.t = float(cfg.dip.down)
		elif b.mode == "touch" and b.t <= 0.0:
			b.mode = "loop"
			_point(b, F)
			b.goal.y = maxf(b.goal.y, 5.0)
			b.beats = 1.8
			goal = _real(b.goal, F)
	var touch := b.mode == "touch"
	b.turn += 1
	if b.turn % 3 == 0 or touch:                              # what it wants is thought out in one picture of three
		_steer(b, at, goal)
	# the lean brings it round
	var full := deg_to_rad(float(cfg.fly.bank))
	b.bank = lerpf(b.bank, b.lean * full, 1.0 - exp(-dt / float(cfg.fly.bank_s)))
	b.yaw = wrapf(b.yaw + 9.8 * tan(b.bank) / maxf(b.v, 4.0) * dt, -PI, PI)
	var fast := 2.0 if touch else b.cruise * (1.15 if b.mode == "gone" else 1.0)
	b.v = move_toward(b.v, fast, dt * (6.0 if touch else 3.0))
	# up and down
	var sea := 0.12 * float(cfg.size)
	if touch and water.is_valid():
		b.want_y = float(water.call(at)) + 0.17
	var climb := clampf((b.want_y - b.pos.y) * (3.0 if touch else 0.8), -float(cfg.fly.sink) * (1.7 if b.mode == "dip" else 1.0), float(cfg.fly.climb) * (1.8 if b.want_y - b.pos.y > 4.0 else 1.0))
	b.vy = lerpf(b.vy, climb, 1.0 - exp(-dt * (6.0 if touch else 2.2)))
	b.pos += Vector3(sin(b.yaw) * b.v + b.carry.x, b.vy, cos(b.yaw) * b.v + b.carry.y) * dt
	var came := Vector3(sin(b.yaw) * b.v, b.vy, cos(b.yaw) * b.v) * dt
	at = Vector2(b.pos.x, b.pos.z)
	var room := low(at)
	b.pos.y = maxf(b.pos.y, maxf(sea, minf(room - 1.0 + smoothstep(1.0, 3.0, room), b.pos.y + 8.0 * dt)))      # (quickly up, but never with a jump: a house may have come under it)
	_hold_off(b, dt, came)
	# its wings
	b.beats -= dt
	b.glide -= dt
	if b.vy > 1.2 or b.v < b.cruise - 1.2 or touch:
		b.beats = maxf(b.beats, 0.35)
	if b.beats <= 0.0 and b.glide <= 0.0:
		b.beats = b.rng.randi_range(cfg.fly.bout[0], cfg.fly.bout[1]) / float(cfg.fly.beats)
		b.glide = b.beats + b.rng.randf_range(cfg.fly.rest[0], cfg.fly.rest[1])
	_wings(b, dt, 1.0 if touch else clampf(0.55 + b.vy * 0.2, 0.5, 1.0) if b.beats > 0.0 else 0.0)
	b.legs = move_toward(b.legs, 1.0 if touch else 0.0, dt * 3.0)
	b.fold = move_toward(b.fold, 0.0, dt * 4.0)
	b.pitch = lerpf(b.pitch, 0.35 if touch else clampf(b.vy / maxf(b.v, 1.0), -0.5, 0.45) * 0.75, 1.0 - exp(-dt * 4.0))
	b.head = lerpf(b.head, clampf(wrapf(atan2(goal.x - at.x, goal.z - at.y) - b.yaw, -PI, PI) * 0.25, -0.5, 0.5), 1.0 - exp(-dt * 3.0))


func _wings(b: Bird, dt: float, strong: float) -> void:
	b.amp = move_toward(b.amp, strong, dt * 3.2)
	if b.amp > 0.01:
		b.phase = fposmod(b.phase + dt * float(cfg.fly.beats) * (0.92 + 0.16 * b.shade), 1.0)


## Which way it leans, and how high it wants to be: towards its goal, but not into a sail, and over what lies ahead.
func _steer(b: Bird, at: Vector2, goal: Vector3) -> void:
	var to := Vector2(goal.x, goal.z) - at
	var off := wrapf(atan2(to.x, to.y) - b.yaw, -PI, PI)
	b.lean = clampf(off * 1.5, -1.0, 1.0)
	b.want_y = goal.y
	if absf(off) > 1.7 and to.length() < 13.0:                 # too near to come round to it: on for a little, then round
		b.lean *= 0.3
	if b.mode == "gone" and b.wait > 0.0:                      # it is not its turn to go yet: one more round
		b.lean = b.sense * 0.6
		b.want_y = b.pos.y
	var dir := Vector2(sin(b.yaw), cos(b.yaw))
	if b.mode == "touch":
		return
	for s: float in [0.45, 1.0, 1.7]:
		var p := at + dir * b.v * s                              # (beside a boat that is under way both are carried along alike)
		var y := b.pos.y + b.vy * s
		if b.mode != "dip":
			var h := low(p) + 0.8
			b.want_y = maxf(b.want_y, h)
		var out := _held(Vector3(p.x, y, p.y), 1.4, b.near)
		if out != Vector3.ZERO:
			if out.y > 0.0:                                         # (over it is the shorter way)
				b.want_y = maxf(b.want_y, y + out.y + 0.6)
				if out.y < 2.0 + b.vy:
					break
			var side := Vector2(out.x, out.z).dot(Vector2(dir.y, -dir.x)) if out.y == 0.0 else b.sense      # (+ = to its left)
			b.lean = (1.0 if side >= 0.0 else -1.0) * (1.0 if s < 1.2 else 0.8)
			break


## Never in a hull, a sail or a mast, whatever it wanted. came: how far it has just flown (seen from the boat): what of that led further in is taken back, so it slides along.
func _hold_off(b: Bird, dt: float, came: Vector3) -> void:
	b.asks -= 1
	if b.asks <= 0:                                            # (the boats it could come to in the next seconds)
		b.asks = 12
		b.near = solids.filter(func(s): return absf(s.at.x - b.pos.x) < 30.0 and absf(s.at.y - b.pos.z) < 30.0)
	if b.near.is_empty():
		return
	var out := _held(b.pos, 0.0, b.near)
	if out != Vector3.ZERO:
		pushed += 1
		if b.mode == "dip":                                       # (another boat lies in its way: not this time)
			b.mode = "loop"
			b.t = 0.0
		var deep := out.length()
		b.pos += out.limit_length(clampf(deep * 14.0, 5.0, 9.0) * dt + maxf(0.0, -came.dot(out / deep)))


## It stands in the wind beside the mast, and drifts a little.
func _hang(b: Bird, dt: float) -> void:
	var F: Dictionary = flocks.get(b.home, {})
	b.t -= dt
	var kind := str(F.get("kind", "")).get_slice("_", 0)
	if F.is_empty() or b.t <= 0.0 or (F.vel as Vector2).length() > float(cfg.dip.still) or float(F.get("side", 0.0)) == -b.sense or not cfg.hang.beside.has(kind):
		b.mode = "loop"
		b.v = 2.5
		b.vy = b.vel.y
		if not F.is_empty():
			_point(b, F)
		return
	var c := b.t * 0.8 + b.no
	var want := _real(_beside(F, kind, b.sense), F) + Vector3(sin(c * 0.9) * 0.35, sin(c * 1.3) * 0.45 + sin(c * 0.5) * 0.4, sin(c * 0.7 + 1.0) * 0.4)
	b.carry = b.carry.lerp(F.vel, 1.0 - exp(-dt * 2.0))
	b.vel += ((want - b.pos) * 1.1 - b.vel * 2.0) * dt
	b.pos += (b.vel + Vector3(b.carry.x, 0, b.carry.y)) * dt
	_hold_off(b, dt, b.vel * dt)
	b.pos.y = maxf(b.pos.y, low(Vector2(b.pos.x, b.pos.z)))
	var off := wrapf(atan2(-wind.x, -wind.y) - b.yaw, -PI, PI)
	var fast := Vector2(b.vel.x, b.vel.z).length()
	if fast > 3.0:                                              # (still on its way there)
		off = wrapf(atan2(b.vel.x, b.vel.z) - b.yaw, -PI, PI)
	b.bank = lerpf(b.bank, clampf(off * 0.6, -0.6, 0.6) + sin(c * 1.9) * 0.05, 1.0 - exp(-dt * 3.0))
	b.yaw = wrapf(b.yaw + clampf(off, -1.0, 1.0) * 1.6 * dt, -PI, PI)
	b.pitch = lerpf(b.pitch, 0.10 + sin(c * 1.3 + 0.6) * 0.05, 1.0 - exp(-dt * 3.0))
	b.beats -= dt
	b.glide -= dt
	if b.glide <= 0.0:
		b.beats = 0.8
		b.glide = b.rng.randf_range(2.5, 6.0)
	_wings(b, dt, 0.4 if b.beats > 0.0 else 0.0)
	b.fade = minf(1.0, b.fade + dt / float(cfg.come.fade))
	b.head = lerpf(b.head, clampf(sin(c * 0.6) * 0.5, -0.5, 0.5), 1.0 - exp(-dt * 2.0))


# ---------------------------------------------------------------- those that sit

func _sit(b: Bird, dt: float) -> void:
	b.fade = minf(1.0, b.fade + dt / float(cfg.come.at_once))
	b.fold = move_toward(b.fold, 1.0, dt * 2.2)
	b.amp = move_toward(b.amp, 0.0, dt * 4.0)
	b.pitch = lerpf(b.pitch, 0.0, 1.0 - exp(-dt * 5.0))
	b.bank = lerpf(b.bank, 0.0, 1.0 - exp(-dt * 5.0))
	b.head_t -= dt
	if b.head_t <= 0.0:
		b.head_t = b.rng.randf_range(cfg.sit.head[0], cfg.sit.head[1])
		b.head_to = b.rng.randf_range(-1.3, 1.3) if b.rng.randf() < 0.75 else 0.0
	b.head = move_toward(b.head, b.head_to, dt * 5.0)
	if perches.has(b.home):                                     # (its ridge has got its real tiles: it stands on those)
		b.pos.y = move_toward(b.pos.y, perches[b.home].at.y + foot(), dt * 2.0)
	b.t -= dt
	if b.t <= 0.0:
		_rises(b)


func _rises(b: Bird) -> void:
	var P: Dictionary = perches.get(b.home, {})
	var from: Vector3 = P.get("from", b.from)
	b.way = [b.pos, b.pos + Vector3(0, 1.0, 0) + (from - b.pos) * 0.12, b.pos.lerp(from, 0.6), from]
	b.mode = "rise"
	b.long = b.pos.distance_to(from) / 5.0
	b.t = 0.0


func _lands(b: Bird, P: Dictionary) -> void:
	var foot_at: Vector3 = P.at + Vector3(0, foot(), 0)
	var far := b.pos.distance_to(foot_at)
	var back: Vector3 = (P.from as Vector3) - foot_at
	b.way = [b.pos, b.pos + Vector3(sin(b.yaw) * b.v, b.vy, cos(b.yaw) * b.v) * 0.45, foot_at + back * 0.18 + Vector3(0, 0.45, 0), foot_at]
	b.mode = "land"
	b.long = far / 3.6
	b.t = 0.0


## Down to its perch, or up from it: a curve through free air.
func _curve(b: Bird, dt: float) -> void:
	var down := b.mode == "land"
	b.t += dt / maxf(0.5, b.long)
	b.fade = minf(1.0, b.fade + dt / float(cfg.come.fade))
	var u := clampf(b.t, 0.0, 1.0)
	var s := 1.0 - pow(1.0 - u, 1.7) if down else pow(u, 1.6)
	var was := b.pos
	var w: Array = b.way
	b.pos = (w[0] as Vector3).bezier_interpolate(w[1], w[2], w[3], s)
	b.vel = (b.pos - was) / dt
	var flat := Vector2(b.vel.x, b.vel.z)
	if flat.length() > 0.5:
		var off := wrapf(atan2(flat.x, flat.y) - b.yaw, -PI, PI)
		b.yaw = wrapf(b.yaw + off * (1.0 - exp(-dt * 6.0)), -PI, PI)
		b.bank = lerpf(b.bank, clampf(off * 0.8, -0.7, 0.7), 1.0 - exp(-dt * 4.0))
	b.carry = Vector2.ZERO
	b.head = lerpf(b.head, 0.0, 1.0 - exp(-dt * 4.0))
	if down:
		_wings(b, dt, smoothstep(0.35, 0.7, u))
		b.legs = smoothstep(0.35, 0.75, u)
		b.pitch = lerpf(b.pitch, 0.55 * smoothstep(0.4, 0.8, u) - 0.25 * (1.0 - u), 1.0 - exp(-dt * 6.0))
		if u >= 1.0:
			b.mode = "sit"
			b.pos = w[3]
			b.t = b.rng.randf_range(cfg.sit.stay[0], cfg.sit.stay[1])
			b.vel = Vector3.ZERO
		return
	_wings(b, dt, 1.0)
	b.fold = move_toward(b.fold, 0.0, dt * 4.5)
	b.legs = move_toward(b.legs, 0.0, dt * 1.2)
	b.pitch = lerpf(b.pitch, 0.4 * (1.0 - u), 1.0 - exp(-dt * 6.0))
	if u >= 1.0:
		b.v = clampf(flat.length(), 3.0, b.cruise)
		b.vy = b.vel.y * 0.5
		b.mode = "loop"
		if b.sits and perches.has(b.home):
			b.t = b.rng.randf_range(cfg.sit.air[0], cfg.sit.air[1])
			_round_perch(b, perches[b.home])
		else:
			b.sits = false
			_away(b, 0)


## A turn in the air near its perch, on the side where there is room.
func _round_perch(b: Bird, P: Dictionary) -> void:
	var from: Vector3 = P.from
	var best := from
	var least := INF
	for i in 6:
		var q := Vector2(from.x, from.z) + Vector2.from_angle(b.rng.randf() * TAU) * b.rng.randf_range(12.0, 28.0)
		var h := low(q) + absf(wrapf(atan2(q.x - b.pos.x, q.y - b.pos.z) - b.yaw, -PI, PI))
		if h < least:
			least = h
			best = Vector3(q.x, maxf(low(q) + 1.5, from.y + b.rng.randf_range(-1.0, 6.0)), q.y)
	b.goal = best


# ---------------------------------------------------------------- how it stands

## Where one stands and how it leans, for the drawing. Bow at +z.
func stands(b: Bird) -> Transform3D:
	var yaw := b.yaw
	if b.carry.length_squared() > 1.0 and b.mode != "hang" and not b.sits:     # taken along by a fast boat it points where it really goes
		var go := Vector2(sin(b.yaw), cos(b.yaw)) * b.v + b.carry
		if go.length_squared() > 1.0:
			yaw = atan2(go.x, go.y)
	return Transform3D((Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -b.pitch) * Basis(Vector3.BACK, -b.bank)).scaled(Vector3.ONE * float(cfg.size)), b.pos)
