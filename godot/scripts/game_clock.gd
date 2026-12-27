class_name GameClock
extends RefCounted
## U1 (25 Dec 2026): the game's clock: paused, 1x, 5x and 10x. Rules only: this file draws nothing. Numbers: data/play.json -> arrivals.speeds, clock.
##
## The clock itself (Coin.clock: seconds since dawn at 1x) goes on smoothly with every frame, and people, mules, carts and boats are drawn by it.
## The rules go by the same clock in equal steps, one at every whole step of the day: however fast the game runs, however long a frame takes,
## the same things happen at the same moments of the game, one after the other. So the town is the same after the same number of days at any speed.
## After a step that changes the town the rules wait until it is drawn (PlotField._rules_wait); what they owe is caught up afterwards.

static var owed := 0.0                    # seconds of the game by which the rules are behind the clock
static var _at := 0.0                     # where in the day the rules have got to
static var _left := -1.0                  # the clock as this file last left it: when it stands elsewhere (a save was loaded, a test set it) the rules go on from there


static func cfg() -> Dictionary:
	Play.ready()
	return Play.cfg.get("clock", {})


## The seconds of the game in a real second at this speed (none named: the one chosen; 0 = paused).
static func times(name := "") -> float:
	Play.ready()
	return float(Play.cfg.arrivals.speeds.get(name if name != "" else Growth.speed, 1.0))


static func paused() -> bool:
	return times() <= 0.0


static func day() -> float:
	Coin.ready()
	return float(Coin.cfg.rent.every_seconds)


## Where in the day the rules have got to (N34: boats are drawn from there on).
static func at() -> float:
	return _at


static func step() -> float:
	return maxf(0.01, float(cfg().get("step", 0.5)))


## So many real seconds go by. A computer too slow for the speed chosen never falls further behind than `at_most`: its clock then goes slower.
## (`whole`: a test that runs the clock on by itself gets all of it.)
static func go(real: float, whole := false) -> void:
	if Coin.clock != _left:
		_at = Coin.clock
		owed = 0.0
	var by := maxf(0.0, real) * times()
	if not whole:
		by = minf(by, maxf(0.0, float(cfg().get("at_most", 12.0)) - owed))
	owed += by


## The next moment for the rules, once the time has come: {} or {"seconds": since the one before, "day_ends": bool}. The clock stands at that very
## moment until done(), so that every rule sees the same hour at every speed.
static func next() -> Dictionary:
	var st := step()
	var full := day()
	var k := floorf(_at / st + 0.0001) + 1.0
	var to := minf(k * st, full)
	if _at + owed < to - 0.00001:
		return {}
	owed = maxf(0.0, owed - (to - _at))
	var ends := to >= full - 0.00001
	_at = 0.0 if ends else to
	Coin.clock = _at
	return {"seconds": to - (k - 1.0) * st, "day_ends": ends}


## V3 (25 Dec 2026): the moment next() would give if it were asked now, without taking it; -1 = none is due, or it ends the day.
static func due() -> float:
	var to := minf((floorf(_at / step() + 0.0001) + 1.0) * step(), day())
	return -1.0 if _at + owed < to - 0.00001 or to >= day() - 0.00001 else to


## V3 (25 Dec 2026): the end of a day goes on, a part in each frame: the clock stands at the moment it began again, as every rule should see the same hour.
static func stand() -> void:
	Coin.clock = _at


## The rules have had their turn: the clock goes on to where people and boats are drawn. It never passes the end of a day before the rules do.
static func done() -> void:
	Coin.clock = minf(_at + owed, maxf(0.0, day() - 0.01))
	_left = Coin.clock


## For a saved game: how far the rules are behind the clock, and back.
static func to_save() -> float:
	return owed if Coin.clock == _left else 0.0


static func from_save(behind: float) -> void:
	owed = maxf(0.0, behind)
	_at = maxf(0.0, Coin.clock - owed)
	_left = Coin.clock
