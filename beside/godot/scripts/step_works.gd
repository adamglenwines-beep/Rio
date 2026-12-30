extends RefCounted
## ST1 (28 Dec 2026, Adam: "build steps one brick at a time like we do other things", "Let's go with 1 minute at normal speed"): the stairs and the ramps that are being built. Rules only,
## nothing is drawn here (scripts/step_works_view.gd). Numbers and words: data/stairs.json `build`. Used by preload, without a class_name.
##
## Until its last stone lies one of these is in this list alone, not among the player's stairs (own_stairs.gd) or ramps (ramps.gd): nobody walks there, and nothing in the town is
## worked out for it. Only its ground is kept free. After its minute, in the game's own time (it goes with the speed buttons and stands still with them), it goes over into those
## lists, and the town follows as it always did. So the click has next to nothing to work out, and what is left at the end is spread over many pictures.
##
## One: {"no": its number, "what": "stairs" / "ramp", "t0": when it was begun,
##   "m": the mark it will be (own_stairs.gd; a ramp: ramps.gd, {} where it is one of the player's own stairs),
##   "F": the flight as StairsTool gives it, without what it belongs to (a ramp: which steps those are: "of", "at", "a", "b", "li", "from", "to"),
##   stairs that get another shape (ST2): "own" = the mark of those that stand and serve until then, "paid" = what was paid or given back for it (StairsTool.change),
##   a ramp also: "r": its shape as Ramps.find gives it (may be {}), "run": {"line", "ys", "half"} a way or a lane that loses its steps, "own": the player's own stairs it is made of,
##   "how": what is kept of those as a ramp, "said": what the player is told in the end}.

const Own := preload("res://scripts/own_stairs.gd")

static var list := []
static var version := 0                    # goes up whenever the list changes
static var _next := 1


static func cfg() -> Dictionary:
	Own.ready()
	return Own.cfg.build


static func words(k: String) -> String:
	return str(cfg().words[k])


## How long one takes, in seconds at normal speed, whatever its length (0 = it stands at once, as before).
static func secs() -> float:
	return float(cfg().secs)


## For test scripts that want stairs and ramps to stand as soon as they are placed.
static func at_once() -> void:
	cfg()["secs"] = 0.0


static func reset() -> void:
	list = []
	version += 1


static func begin(w: Dictionary) -> Dictionary:
	w["no"] = _next
	w["t0"] = HarbourSite.now()
	_next += 1
	list.append(w)
	version += 1
	return w


static func drop(w: Dictionary) -> void:
	for i in list.size():
		if is_same(list[i], w):
			list.remove_at(i)
			version += 1
			return


## How far one is, 0 to 1.
static func share(w: Dictionary) -> float:
	return clampf((HarbourSite.now() - float(w.t0)) / maxf(0.001, secs()), 0.0, 1.0)


## The one that will be this mark, or that makes a ramp of it; {} = none.
static func of_mark(m: Dictionary) -> Dictionary:
	for w in list:
		if is_same(w.m, m) or is_same(w.get("own"), m):
			return w
	return {}


## The ramp that is being made of these steps; {} = none. F as RampTool.under gives it.
static func of_steps(F: Dictionary) -> Dictionary:
	for w in list:
		if w.what != "ramp" or str(w.F.of) != str(F.get("of", "")):
			continue
		if F.of == "own" and is_same(w.get("own"), F.m) or F.of == "lane" and int(w.F.li) == int(F.li) and int(w.F.from) < int(F.to) and int(w.F.to) > int(F.from) \
				or not F.of in ["own", "lane"] and (w.F.at as Vector2).distance_to(F.at) < 0.3:
			return w
	return {}


static func to_save() -> Array:
	return list.map(func(w):
		var o := {"what": w.what, "t0": w.t0, "F": var_to_str(w.F)}
		if w.what == "stairs":
			o["m"] = Own.mark_out(w.m)
			if w.has("own"):                                          # ST2
				o["paid"] = w.paid
				for i in Own.made.size():
					if is_same(Own.made[i], w.own):
						o["own"] = i
			return o
		o.merge({"m": Ramps.mark_out(w.m), "r": var_to_str(w.r), "run": var_to_str(w.run), "how": var_to_str(w.how), "said": w.said})
		if w.has("own"):
			for i in Own.made.size():
				if is_same(Own.made[i], w.own):
					o["own"] = i
		return o)


## After the player's own stairs: a ramp made of one of those finds it by its place in that list.
static func from_save(old) -> void:
	reset()
	for o in (old if old is Array else []):
		var w := {"what": str(o.what), "F": str_to_var(str(o.F))}
		if w.what == "stairs":
			w["m"] = Own.mark_in(o.m)
			if o.has("own"):                                          # ST2
				if int(o.own) >= Own.made.size():
					continue
				w["own"] = Own.made[int(o.own)]
				w["paid"] = o.paid
		else:
			w.merge({"m": Ramps.mark_in(o.m), "r": str_to_var(str(o.r)), "run": str_to_var(str(o.run)), "how": str_to_var(str(o.how)), "said": str(o.said)})
			if o.has("own"):
				if int(o.own) >= Own.made.size():
					continue
				w["own"] = Own.made[int(o.own)]
		begin(w)
		w["t0"] = float(o.t0)
