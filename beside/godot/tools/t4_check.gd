extends SceneTree
## T4 check: the month after 8 sunrises, and the words. godot --headless --path godot --script tools/t4_check.gd
func _init():
	NewTime.ready()
	NewTime.on = true
	var seen := []
	for d in range(1, 10):
		seen.append("%d: %s" % [d, NewTime.month_words(d)])
	print("T4 check: ", ", ".join(seen))
	var w := NewTime.weekly("Rent day: 12 coin a day, for 2 days. Today it rained; daily upkeep. Midday.")
	print("T4 check: words: ", w)
	var ok := NewTime.month_words(1) == "early April" and NewTime.month_words(3) == "late April" and NewTime.month_words(9) == "early June" and w == "Rent week: 12 coin a week, for 2 weeks. Today it rained; weekly upkeep. Midday."
	print("T4 check: %s" % ("PASS" if ok else "FAIL"))
	quit()
