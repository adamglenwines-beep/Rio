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
	if (cfg.tools as Array).size() != 5:
		failed += 1
		print("FAIL: the tool bar should have five tools")
	print("UI tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
