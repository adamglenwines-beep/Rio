class_name MapLayers
extends RefCounted
## Overnight 5 (v1.159): which map layers are shown (the Map layers button). State only; numbers and
## names in data/map_layers.json. `version` goes up on every change, so drawing code can follow it.

static var cfg := {}
static var on := {}
static var version := 0


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/map_layers.json"))
		on = (cfg.layers as Dictionary).duplicate()


static func shown(layer: String) -> bool:
	ready()
	if quiet and clean_on() and (cfg.clean.layers as Array).has(layer):
		return false                                          # v1.282: a clean view while no building tool is chosen
	return bool(on.get(layer, true))


## v1.282: is the layer ticked in the Map layers menu (whether or not the clean view hides it just now)?
static func ticked(layer: String) -> bool:
	ready()
	return bool(on.get(layer, true))


## v1.282, the clean view (data/map_layers.json clean): with no building tool chosen, the resource and spring rings and their signs are
## not drawn, so the town is seen as it is. `quiet` = no tool chosen (the field says). v1.404: the round icons far off do not go by it.
## The tick is the player's, not the saved game's, so it is kept on its own, as the picture setting is (Quality).
const FILE := "user://map_layers.json"
static var quiet := false
static var clean := -1
static func clean_on() -> bool:
	ready()
	if clean < 0:
		clean = 1 if bool(cfg.get("clean", {}).get("on", false)) else 0
		if FileAccess.file_exists(FILE):
			var kept = JSON.parse_string(FileAccess.get_file_as_string(FILE))
			if kept is Dictionary and kept.has("clean"):
				clean = 1 if bool(kept.clean) else 0
		if OS.get_cmdline_user_args().has("--nocleanview"):
			clean = 0
	return clean == 1


static func set_clean(v: bool) -> void:
	clean = 1 if v else 0
	version += 1
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"clean": v}))


## v1.404: how far the round icons have come in (0 to 1) with the camera this many metres off.
static func icons_at(dist: float) -> float:
	ready()
	return smoothstep(float(cfg.icons_from), float(cfg.icons_full), dist)


## ... how large they are then: smaller with the island once they are full, so that they do not pile up on it.
static func icon_size(dist: float) -> float:
	ready()
	return clampf(float(cfg.icons_full) / maxf(dist, 1.0), float(cfg.icon_least), 1.0)


## ... and how much is left of the word signs, which go as the icons come.
static func signs_at(dist: float) -> float:
	ready()
	return 1.0 - smoothstep(float(cfg.signs_from), float(cfg.signs_gone), dist)


## RINGS1 (30 Dec 2026): is this kind of spot marked at all (data/map_layers.json marked.never)? Fish is not: it can be caught anywhere, and its spots are for the rules alone.
static func marked(kind: String) -> bool:
	ready()
	return not (cfg.marked.never as Array).has(kind)


## ... and close by, with rings, tints and signs, just now? Only what the tool in hand needs, unless the clean view is off (then every layer that is ticked).
static func near(layer: String, kind: String) -> bool:
	return ticked(layer) and marked(kind) and (not clean_on() or needs.has(layer) or needs.has(kind))


static var needs := []                     # the layers and kinds that are shown close by now
static var _hand := []                     # [the tool, the building or the work in it] they were found for
static var _asked := {}                    # who asks for more -> {"show": [layers or kinds], "tools": [with these tools in hand]}


## What the player has in hand (asked every frame: nothing is worked out unless it is another tool).
static func in_hand(tool: String, building: String, work: String) -> void:
	var now := [tool, building if tool == "place" else work if tool == "paint" else ""]
	if now != _hand:
		_hand = now
		_find_needs()


## What a tool needs to be seen: layers or kinds of spot.
static func needed_by(tool: String, what := "") -> Array:
	ready()
	if tool == "place":
		Households.ready()
		Outposts.ready()
		var S = Households.cfg.services.get(what, {})
		if S is Dictionary and bool(S.get("needs_spring", false)):
			return ["springs"]
		return (Outposts.cfg.kinds as Dictionary).keys() if S is Dictionary and bool(S.get("outpost", false)) else []
	if tool == "paint":
		Trades.ready()
		var T = Trades.cfg.trades.get(what, {})
		return [str(T.near)] if T is Dictionary and T.has("near") else []
	return (cfg.marked.tools as Dictionary).get(tool, [])


## Something on the screen speaks of a kind of spot (a line of the goal box, a hint): it is shown as well while one of these tools is in hand. Nothing to show: it has gone.
static func point_to(who: String, show := [], tools := []) -> void:
	var now := {"show": show, "tools": tools}
	if show.is_empty() and _asked.erase(who) or not show.is_empty() and _asked.get(who, {}) != now:
		if not show.is_empty():
			_asked[who] = now
		_find_needs()


## The lines of the goal box, as they stand there now.
static func goal_says(rows: Array) -> void:
	ready()
	for id in cfg.marked.goals:
		var G: Dictionary = cfg.marked.goals[id]
		point_to("goal " + str(id), G.show if rows.any(func(r) -> bool: return str(r.id) == id) else [], G.tools)


static func _find_needs() -> void:
	var tool := str(_hand[0]) if not _hand.is_empty() else ""
	var now := needed_by(tool, str(_hand[1]) if not _hand.is_empty() else "").duplicate()
	for who in _asked:
		if (_asked[who].tools as Array).has(tool):
			now.append_array(_asked[who].show)
	if now != needs:
		needs = now
		version += 1


static func set_quiet(q: bool) -> void:
	if q != quiet:
		quiet = q
		version += 1


static func set_layer(layer: String, show: bool) -> void:
	ready()
	on[layer] = show
	version += 1
