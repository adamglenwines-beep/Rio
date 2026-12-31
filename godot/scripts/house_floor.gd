class_name HouseFloor
extends RefCounted
## N9 (27 Dec 2026): how high a house's ground floor lies. Rules only. A new road up the hill behind a row made a house jump up a storey, because the floor was worked
## out anew from the nearest lane, however high and whichever side. Now the floor comes from what lies before its front: its own lane, else a lane close before its door,
## else the ground there (which is the piazza, where there is one). And an approved house keeps the floor it was given (with its stored plot, Play.fixed), whatever is
## built round it. Only raising or lowering the piazza takes the houses at it along (follow). Numbers: data/plots.json "floor".

const GIVES := ["floor_y", "front_rise", "door_at"]


static var _cfg := {}

static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = (JSON.parse_string(FileAccess.get_file_as_string("res://data/plots.json")) as Dictionary).floor
	return _cfg


## The height at one end of a house's front. p = a spot before its wall, out = the way its front looks; own, near = the nearest point of its own lane, and of any lane:
## [where, how high], or [] for none; ground = the height of the ground, or the piazza, at p.
static func at_door(p: Vector2, out: Vector2, own: Array, near: Array, ground: float) -> float:
	for k in 2:
		var lane: Array = own if k == 0 else near
		if lane.is_empty():
			continue
		var to: Vector2 = lane[0] - p
		if to.length() < float(cfg().own_within if k == 0 else cfg().lane_within) and to.dot(out) > -float(cfg().behind):
			return lane[1]
	return ground


## What an approved house keeps: kept = what it was given before ({} = nothing yet), h = the house with what would be worked out today, lived_in = whether a family is in
## it. Its floor stays, unless its plot was drawn anew, or nobody lives there yet and what lies before its door has been raised over its floor.
static func settle(kept: Dictionary, h: Dictionary, lived_in := false) -> Dictionary:
	if not kept.is_empty() and kept.a == h.a and kept.b == h.b and (lived_in or float(h.floor_y) <= float(kept.gives.floor_y) + float(cfg().door_under)):
		return kept
	var out := {"a": h.a, "b": h.b, "gives": {}}
	for k in GIVES:
		out.gives[k] = h[k]
	return out


## LEVELS (31 Dec 2026): is this house sunk into a terrace, because it took its floor from a road below the wall before v1.602? Asked once of each house (kept "seen"): then its floor is
## settled anew. flat = how high the terrace lies before its door (NAN = none there).
static func sunk(kept: Dictionary, today: float, flat: float, step: float) -> bool:
	return not is_nan(flat) and today - float(kept.gives.floor_y) > step and absf(today - flat) < step


## The player raised or lowered a piazza. kept = what the house was given; was = what would have been worked out just before, with "step" = how far the paving went under
## its whole front (0 = its front is not on it); now = what would be worked out since. A house on the paving goes with it; one on a lane that went too is settled anew,
## or, where it had kept its floor against something built later, goes as far as the lane did. Where nothing before its door went, nothing changes.
static func follow(kept: Dictionary, was: Dictionary, now: Dictionary) -> Dictionary:
	var out: Dictionary = kept.duplicate(true)
	if float(was.step) != 0.0:
		out.gives.floor_y = float(kept.gives.floor_y) + float(was.step)
	elif absf(float(now.floor_y) - float(was.floor_y)) < float(cfg().still) and absf(float(now.front_rise) - float(was.front_rise)) < float(cfg().still):
		return kept
	elif absf(float(kept.gives.floor_y) - float(was.floor_y)) < float(cfg().still):
		for k in GIVES:
			out.gives[k] = now[k]
	else:
		out.gives.floor_y = float(kept.gives.floor_y) + float(now.floor_y) - float(was.floor_y)
	return out
