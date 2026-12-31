class_name TunaRun
extends RefCounted
## TUNA1 (30 Dec 2026): the tuna run. In a few weeks of spring and early summer a tartana brings more tuna than its everyday 5; in every other week it is as it always was: a gift, never a loss.
## Rules only, no drawing. The numbers: data/trades.json, trades.fishing.fleet.run. Who asks: Trades.fleet_of (the day's sum), PlotField.tuna_more (what the boats land), the clock's plate (the small tuna),
## the town's book. Nothing is remembered but the button in Test tools, which is a setting: so there is nothing to clear for a new game or a load.

static var mode := ""                  # "year": as the year goes, "always": every week is the best week (to look at it), "off": 5 a day all year. "" = not asked for yet


static func ready() -> void:
	Trades.ready()
	RealCarry.ready()
	if mode == "":
		mode = "off" if "--notunarun" in OS.get_cmdline_user_args() or not bool(C().get("on", false)) else "always" if "--tunaalways" in OS.get_cmdline_user_args() else "year"


static func C() -> Dictionary:
	return Trades.cfg.trades.fishing.fleet.get("run", {})


## What a tartana brings of it on an everyday day.
static func usual() -> int:
	return int(Trades.cfg.trades.fishing.fleet.catch.tartana.get(str(C().get("good", "tuna")), 0))


## What a tartana brings in week `day` (as the top bar counts: Records.today) while the tuna run; 0 = they do not. Never less than on other days.
static func each(day: int) -> int:
	ready()
	if mode == "off" or Trades.fleet_off or not RealCarry.on or C().is_empty():   # (without Real carrying there are no seasons)
		return 0
	var n := 0
	if mode == "always":
		for s in C().weeks:
			for w in C().weeks[s]:
				n = maxi(n, int(C().weeks[s][w]))
	else:
		var Z: Dictionary = RealCarry.cfg.seasons
		var per := maxi(1, int(Z.per_season))
		var d := maxi(0, day - 1)
		var weeks: Dictionary = C().weeks.get(str(Z.names[(d / per) % (Z.names as Array).size()]), {})
		n = int(weeks.get(str(d % per + 1), 0))
	return n if n > usual() else 0


## For the day's sum of a town (Trades.work): {} in every other week, so that nothing at all is different then.
static func for_day(day: int) -> Dictionary:
	var n := each(day)
	return {"run": {str(C().good): n}, "run_words": words("why", day)} if n > 0 else {}


## The day's plan is made at dawn from the sum of the evening before: so many more (or fewer) a house's tartanas land than that sum says, when the weeks are not alike.
static func more(w: Dictionary, house: String, day: int) -> int:
	var boats := int((w.get("tartanas_out", {}) as Dictionary).get(house, 0))
	if boats == 0:
		return 0
	return boats * (maxi(usual(), each(day)) - maxi(usual(), int((w.get("run", {}) as Dictionary).get(str(C().get("good", "tuna")), 0))))


## The words at the small tuna in the clock's plate, and in Production.
static func words(key: String, day: int) -> String:
	return str(C().words[key]).format({"n": each(day), "usual": usual()})


static func next_mode() -> void:
	ready()
	mode = {"year": "always", "always": "off", "off": "year"}[mode]
