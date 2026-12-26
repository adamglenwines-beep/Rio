class_name StepAshore
extends RefCounted
## Y8 (26 Dec 2026): at a quay or a pier the crew of a fishing boat fades out aboard and in ashore, in about half a second, instead of being here one moment and there the next. Adam: "a very short fade
## out, fade in? I'm thinking half a second. But I wouldn't want that to add to the berthing time." Rules only: nothing here draws, and nothing here changes when a boat is home or its fish ashore.
## Aboard it follows the clock (aboard(), asked by field_harbour.gd _sail_boats); ashore it begins when the rules send him off (live_view.gd _comes_ashore). Seconds here are real ones, whatever the game's
## speed. Numbers: data/berthing.json "fade". Off (as before) with --sharpstep.


static func on() -> bool:
	Berthing.ready()
	return bool(Berthing.cfg.fade.on)


## How much of the crew is to be seen aboard, 0 to 1. since: seconds since the boat left its berth, left: until they step out of it.
static func aboard(since: float, left: float) -> float:
	if not on():
		return 1.0
	var F: Dictionary = Berthing.cfg.fade
	return clampf(minf(since / float(F.boards), left / float(F.out)), 0.0, 1.0)


## The rules look at the harbour every half second of the game (GameClock.step), and send a boat's fish off at the first look after it is home: so many seconds later than `home` (seconds of the day).
static func waits(home: float) -> float:
	if not on():
		return 0.0
	var st := GameClock.step()
	return ceilf(home / st - 0.000001) * st - home


## How far he has walked when the rules say `metres`: he sets off slowly (he is still half there), and has caught up after `joins` metres.
static func sets_off(metres: float, joins: float) -> float:
	if metres >= joins or metres <= 0.0:
		return metres
	var t := metres / joins
	return joins * t * t * (2.0 - t)


## How much of him is seen ashore one frame later. was: before; seconds: since then; left: seconds until he is gone again at the end of his way back (INF: he stays, or goes on at once).
static func ashore(was: float, seconds: float, left := INF) -> float:
	var F: Dictionary = Berthing.cfg.fade
	return clampf(minf(was + seconds / float(F["in"]), left / float(F.out)), 0.0, 1.0)
