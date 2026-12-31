extends SceneTree
## RINGS1 (30 Dec 2026): what is marked close by with which tool in hand (data/map_layers.json marked, scripts/map_layers.gd). Fish never; Functions the resource spots; a tool that needs one kind that one; the rest nothing.
##   godot --headless --path godot -s tests/marks_needed_test.gd

const KINDS := ["stone", "woods", "fishing", "vines", "shellfish", "lemons", "fibre", "clay", "olives", "anchovies", "salt", "spring", "goats"]
var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


## The kinds that are marked close by now.
func seen() -> Array:
	return KINDS.filter(func(k) -> bool: return MapLayers.near("springs" if k == "spring" else "resources", k))


func is_seen(want: Array, what: String) -> void:
	var now := seen()
	want = want.duplicate()
	want.sort()
	now.sort()
	ok(now == want, "%s: %s, and not %s" % [what, want, now])


func _init() -> void:
	MapLayers.ready()
	GameUI.ready()
	Households.ready()
	Trades.ready()
	Outposts.ready()
	MapLayers.clean = 1
	var all := KINDS.filter(func(k) -> bool: return not k in ["fishing", "spring"])
	# the buttons of the tool bar, and the tools without a button there
	var tools: Array = (GameUI.cfg.tools as Array).map(func(t) -> String: return str(t.id)) + ["select", "decor", "delete", "suggest"]
	for t: String in tools:
		if t == "place":
			continue
		MapLayers.in_hand(t, "fountain", "quarry")
		is_seen(all if t == "use" else [], "the tool '%s'" % t)
	MapLayers.in_hand("spring", "fountain", "quarry")
	is_seen(["spring"], "a spring is chosen for a new town")
	# Build: what stands on a spring, and the camp; nothing else
	for k: String in Households.cfg.services:
		if not Households.cfg.services[k] is Dictionary:
			continue
		var S: Dictionary = Households.cfg.services[k]
		MapLayers.in_hand("place", k, "fishing")
		is_seen(["spring"] if bool(S.get("needs_spring", false)) else ["stone", "woods"] if k == "outpost" else [], "Build: " + k)
	MapLayers.in_hand("place", "outpost", "fishing")
	for k in Outposts.cfg.kinds:
		ok(MapLayers.near("resources", str(k)), "a camp can stand at %s, so it is marked" % k)
	# the brush of a function: what that work must live near
	for u: String in Trades.cfg.trades:
		var T = Trades.cfg.trades.get(u, {})
		if T is Dictionary:
			MapLayers.in_hand("paint", "fountain", u)
			is_seen([str(T.near)] if T.has("near") else [], "the brush of " + u)
	MapLayers.in_hand("paint", "", "quarry")
	is_seen(["stone"], "the quarry its stone")
	MapLayers.in_hand("paint", "", "fishing")
	is_seen([], "a fishing family: nothing")
	# what the goal box speaks of, with the tools that mend it, and gone when the line goes
	MapLayers.in_hand("draw", "", "")
	MapLayers.goal_says([{"id": "more"}, {"id": "woods"}])
	is_seen(["woods"], "Roads, and the goal box wants a home near the woods")
	MapLayers.in_hand("zone", "", "")
	is_seen(["woods"], "Plots, likewise")
	MapLayers.in_hand("gaps", "", "")
	is_seen([], "Fill a gap: nothing, whatever the goal box says")
	MapLayers.in_hand("select", "", "")
	is_seen([], "no tool: nothing")
	MapLayers.in_hand("zone", "", "")
	var v := MapLayers.version
	for i in 5:
		MapLayers.in_hand("zone", "", "")
		MapLayers.goal_says([{"id": "woods"}])
	ok(MapLayers.version == v, "the same again: nothing is looked at anew")
	MapLayers.goal_says([])
	is_seen([], "the line has gone, and so has its mark")
	# the names used in the data are names there are
	GoalBox.ready()
	for id in MapLayers.cfg.marked.goals:
		ok(GoalBox.cfg.steps.has(id), "'%s' is a line of the goal box" % id)
	for k in MapLayers.cfg.marked.never:
		ok(KINDS.has(k), "'%s' is a kind of spot" % k)
	# the player's own ticks: the clean view off shows every layer that is ticked, fish still not
	MapLayers.clean = 0
	MapLayers.in_hand("select", "", "")
	is_seen(KINDS.filter(func(k) -> bool: return k != "fishing"), "the clean view is off: all but fish")
	MapLayers.set_layer("resources", false)
	is_seen(["spring"], "Resource spots unticked")
	MapLayers.set_layer("resources", true)
	MapLayers.clean = -1
	# the rules still have their fishing spots, and Island.resources() is as it was
	Island.reset()
	Island.only_home = false
	ok(Island.ready() and Island.resources("fishing").size() >= 10, "the fishing spots are still there for the rules (%d)" % Island.resources("fishing").size())
	print("Marks needed tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
