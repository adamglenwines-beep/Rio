extends SceneTree
## The screen's colours by numbers (U1): every text colour against every background it sits on
## must differ by at least data/ui.json -> min_contrast. godot --headless --path godot -s tests/ui_test.gd

func _init() -> void:
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/ui.json"))
	var checks := 0
	var failed := 0
	var c := func(n: String) -> Color:
		return Color(cfg.colours[n][0], cfg.colours[n][1], cfg.colours[n][2])
	var alpha := float(cfg.colours.panel_alpha)
	# a panel is a little see-through: check against the worst the scene can do behind it (white foam, black shadow)
	var backs := {"raised": c.call("raised"), "raised_hover": c.call("raised_hover"), "problem_plate": c.call("problem_plate"),
		"panel over white": (c.call("panel") as Color).lerp(Color.WHITE, 1.0 - alpha), "panel over black": (c.call("panel") as Color).lerp(Color.BLACK, 1.0 - alpha)}
	for text in ["text", "quiet", "heading", "problem"]:
		for back in backs:
			if back == "problem_plate" and text != "text":
				continue
			var want := float(cfg.min_contrast.heading if text == "heading" else cfg.min_contrast.text)
			var got: float = GameUI.contrast(c.call(text), backs[back])
			checks += 1
			if got < want:
				failed += 1
				print("FAIL: %s on %s is %.2f to 1, needs %.1f" % [text, back, got, want])
			else:
				print("ok: %s on %s is %.1f to 1" % [text, back, got])
	for key in ["fade_in", "hover_delay"]:
		checks += 1
		if not cfg.has(key) or float(cfg[key]) <= 0.0:
			failed += 1
			print("FAIL: ui.json has no ", key)
	checks += 1
	var ids: Array = (cfg.tools as Array).map(func(k): return str(k.id))
	var bar: Array = (cfg.tools as Array).filter(func(k): return not k.has("in")).map(func(k): return str(k.id))
	if ids.size() != 12 or bar != ["draw", "zone", "approve", "edit", "use", "boxes", "place", "terrace", "logistics", "production"] or str(_tool(cfg, "cart").get("in", "")) != "draw" or str(_tool(cfg, "gaps").get("in", "")) != "place":   # DEMO-ICONS1 (2 Jan 2027): Adam's picture; Cart road inside Roads, Fill a gap inside Build; Plots shown with its switch, Change plots beside Approve plots
		failed += 1
		print("FAIL: the tool bar should be Roads, Plots, Approve plots, Change plots, Functions, Boxes, Build, Terraces, Logistics, Production (DEMO-ICONS1), with Cart road inside Roads and Fill a gap inside Build: %s" % str(bar))
	# F3: the Build groups. Every placeable thing of the game is in one group and only one
	var play: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/play.json"))
	var hh: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/households.json"))
	var seen := {}
	var rest := 0
	for g in cfg.build_groups:
		rest += 1 if bool(g.get("rest", false)) else 0
		for k in g.kinds:
			seen[k] = int(seen.get(k, 0)) + 1
			checks += 1
			if not hh.services.has(k):
				failed += 1
				print("FAIL: the Build group %s names %s, which is not a placeable thing" % [g.name, k])
	for k in play.services:
		checks += 1
		if int(seen.get(k, 0)) != 1 and not (rest == 1 and not seen.has(k)):
			failed += 1
			print("FAIL: %s is in %d Build groups (one wanted)" % [k, int(seen.get(k, 0))])
	checks += 1
	if rest != 1 or (cfg.build_groups as Array).size() > 6:
		failed += 1
		print("FAIL: the Build strip wants one group marked rest and at most six groups (one slim row)")
	# K6: everything the fresh-start game builds must be something a PLAYER can build (the trade post and
	# the outpost camp were missing from the Build list from v1.93 to v1.99), and every card has its picture
	var fresh: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/fresh_start.json"))
	var icons: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/icons.json")).build_cards
	var wanted := {}
	for st in fresh.plan:
		if str(st.do) == "place":
			wanted[str(st.kind)] = true
		elif str(st.do) == "outpost":
			wanted["outpost"] = true
	wanted["trade_post"] = true
	for k in wanted:
		checks += 1
		if not (play.services as Array).has(k):
			failed += 1
			print("FAIL: the fresh-start game builds a %s, but it is not in the Build list (play.json services)" % k)
	for k in play.services:
		checks += 1
		var pic := str(cfg.icons.cards.get(k, ""))
		if pic == "" or not icons.has(pic) or not FileAccess.file_exists(str(icons[pic].file)):
			failed += 1
			print("FAIL: the Build card for %s has no picture (%s)" % [k, pic])
	print("UI tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)


static func _tool(cfg: Dictionary, id: String) -> Dictionary:
	for t in cfg.tools:
		if str(t.id) == id:
			return t
	return {}
